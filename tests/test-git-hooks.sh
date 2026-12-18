#!/usr/bin/env bash
set -euo pipefail

dotfiles=$(cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d)
scratch=$(cd "$scratch" && pwd -P)
trap 'rm -rf "$scratch"' EXIT
# No real user config, credentials, or hooks are used by these fixtures.
export HOME="$scratch/home with spaces" GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL="$scratch/gitconfig"
mkdir -p "$HOME"
ln -s "$dotfiles" "$HOME/.dotfiles"
hooks="$HOME/.dotfiles/git_hooks"

setup_hooks() {
    # Load only the setup function, avoiding unrelated shell startup effects.
    zsh -fc 'eval "$(sed -n "/^function git_hooks_setup()/,/^}/p" "$1")"; git_hooks_setup' \
        test "$dotfiles/.function_declarations.sh"
}
fail() { echo "FAIL: $*" >&2; exit 1; }

# Preserve unrelated includes and global hooks paths.
printf '[alias]\n    fixture = status\n' > "$scratch/unrelated.config"
git config --global --add include.path "$scratch/unrelated.config"
git config --global core.hooksPath "$scratch/other hooks"
setup_hooks
# Simulate an accidental duplicate registration; setup must collapse it.
git config --global --add include.path "$hooks/config"
setup_hooks
[ "$(git config --global --fixed-value --get-all include.path "$hooks/config" | wc -l | tr -d ' ')" = 1 ] || fail 'duplicate config registration'
[ "$(git config --global core.hooksPath)" = "$scratch/other hooks" ] || fail 'replaced unrelated hooksPath'
[ "$(git config --get alias.fixture)" = status ] || fail 'lost unrelated include'
git hook list post-checkout | grep -q dotfiles-copy-env || fail 'native hook not registered'
echo 'PASS: native registration deduplicates its include and preserves unrelated config'
# Remove the fixture's unrelated hooksPath so subsequent tests use .git/hooks.
git config --global --unset core.hooksPath

mkdir "$scratch/unsupported-git"
printf '#!/bin/sh\nexit 129\n' > "$scratch/unsupported-git/git"
chmod +x "$scratch/unsupported-git/git"
cp "$GIT_CONFIG_GLOBAL" "$scratch/config-before-unsupported"
if PATH="$scratch/unsupported-git:$PATH" setup_hooks; then fail 'accepted unsupported Git'; fi
cmp "$GIT_CONFIG_GLOBAL" "$scratch/config-before-unsupported" || fail 'unsupported Git changed config'
echo 'PASS: unsupported Git is rejected without changing global config'

repo="$scratch/main repo"
git init -q "$repo"
git -C "$repo" config user.name Test
git -C "$repo" config user.email test@example.invalid
printf '.env\n' > "$repo/.gitignore"
git -C "$repo" add .gitignore
git -C "$repo" commit -qm initial
printf 'TEST_ENV=main\n' > "$repo/.env"
chmod 600 "$repo/.env"
cat > "$repo/.git/hooks/post-checkout" <<'HOOK'
#!/bin/sh
[ -f .env ] || exit 15
printf '%s\n' "$@" > checkout-args
HOOK
chmod +x "$repo/.git/hooks/post-checkout"

wt="$scratch/linked worktree"
git -C "$repo" worktree add -qb linked "$wt"
[ -f "$wt/.env" ] && [ ! -L "$wt/.env" ] || fail 'worktree env is not a regular file'
cmp "$repo/.env" "$wt/.env" || fail 'worktree env contents'
[ "$(stat -f %Lp "$wt/.env" 2>/dev/null || stat -c %a "$wt/.env")" = 600 ] || fail 'env permissions'
[ "$(tail -n 1 "$wt/checkout-args")" = 1 ] || fail 'local checkout hook arguments'
other_wt="$scratch/other worktree"
git -C "$repo" worktree add -qb other "$other_wt"
printf 'TEST_ENV=changed\n' > "$wt/.env"
[ "$(cat "$repo/.env")" = TEST_ENV=main ] || fail 'worktree edit changed the main env'
[ "$(cat "$other_wt/.env")" = TEST_ENV=main ] || fail 'worktree edit changed another worktree env'
printf 'TEST_ENV=refreshed\n' > "$repo/.env"
(cd "$wt" && "$hooks/copy-env" old new 1)
[ "$(cat "$wt/.env")" = TEST_ENV=changed ] || fail 'source update overwrote worktree env'
[ "$(cat "$other_wt/.env")" = TEST_ENV=main ] || fail 'source update changed another worktree env'
echo 'PASS: real worktree creation copies .env with independent contents and preserved permissions'

rm "$wt/.env"
printf 'TEST_ENV=own\n' > "$wt/.env"
(cd "$wt" && "$hooks/copy-env" old new 1)
[ "$(cat "$wt/.env")" = TEST_ENV=own ] || fail 'overwrote an existing env'
rm "$wt/.env"
ln -s missing-env "$wt/.env"
(cd "$wt" && "$hooks/copy-env")
[ "$(readlink "$wt/.env")" = missing-env ] || fail 'overwrote dangling symlink'
rm "$wt/.env"
ln -s "$repo/.env" "$wt/.env"
(cd "$wt" && "$hooks/copy-env")
[ "$(readlink "$wt/.env")" = "$repo/.env" ] || fail 'overwrote existing symlink'
rm "$wt/.env"
rm "$repo/.git/hooks/post-checkout"
(cd "$wt" && "$hooks/copy-env" old new 0)
[ ! -e "$wt/.env" ] || fail 'copied during a file checkout'
rm "$repo/.env"
printf 'UNRELATED=parent\n' > "$scratch/.env"
(cd "$wt" && "$hooks/copy-env" old new 1)
[ ! -e "$wt/.env" ] || fail 'copied unrelated parent env'
echo 'PASS: existing files, dangling links, file checkouts, and absent source are handled'

# A tracked relative hooksPath stands in for any tool, including Husky.
relative_hooks='.custom hooks'
mkdir "$repo/$relative_hooks"
cat > "$repo/$relative_hooks/post-checkout" <<'HOOK'
#!/bin/sh
[ -f .env ] || exit 15
printf '%s\n' "$@" > custom-checkout-args
exit "${DOTFILES_TEST_CHECKOUT_EXIT:-0}"
HOOK
cat > "$repo/$relative_hooks/pre-push" <<'HOOK'
#!/bin/sh
printf '%s\n' "$@" > push-args
cat > push-stdin
exit 23
HOOK
chmod +x "$repo/$relative_hooks/"*
git -C "$repo" add "$relative_hooks"
git -C "$repo" commit -qm 'add repository hooks'
git -C "$repo" config core.hooksPath "$relative_hooks"
printf 'TEST_ENV=custom\n' > "$repo/.env"
custom_wt="$scratch/custom worktree"
git -C "$repo" worktree add -qb custom "$custom_wt"
[ ! -L "$custom_wt/.env" ] && [ "$(cat "$custom_wt/.env")" = TEST_ENV=custom ] || fail 'copy with relative hooksPath'
[ "$(tail -n 1 "$custom_wt/custom-checkout-args")" = 1 ] || fail 'custom post-checkout arguments'
[ "$(git -C "$repo" config core.hooksPath)" = "$relative_hooks" ] || fail 'changed local hook configuration'
echo 'PASS: native copy and custom relative hooksPath both run on worktree creation'

printf 'push input\n' > "$scratch/push-input"
result=0
git -C "$custom_wt" hook run --to-stdin="$scratch/push-input" pre-push -- origin 'remote with spaces' || result=$?
[ "$result" = 23 ] || fail 'repository hook exit code'
[ "$(cat "$custom_wt/push-stdin")" = 'push input' ] || fail 'repository hook stdin'
[ "$(tail -n 1 "$custom_wt/push-args")" = 'remote with spaces' ] || fail 'repository hook arguments'
result=0
DOTFILES_TEST_CHECKOUT_EXIT=24 git -C "$custom_wt" switch -qc failing-checkout || result=$?
[ "$result" -ne 0 ] || fail 'post-checkout failure was swallowed'
echo 'PASS: repository hook stdin, arguments, and failure status are preserved by Git'

absolute_hooks="$scratch/absolute hooks"
mkdir "$absolute_hooks"
cp "$repo/$relative_hooks/post-checkout" "$absolute_hooks/post-checkout"
git -C "$repo" -c core.hooksPath="$absolute_hooks" worktree add -qb absolute "$scratch/absolute worktree"
[ -f "$scratch/absolute worktree/.env" ] || fail 'copy with absolute hooksPath'
[ -f "$scratch/absolute worktree/custom-checkout-args" ] || fail 'absolute path hook missing'
# Native hooks respect the repository's explicit opt-out.
git -C "$repo" config hook.dotfiles-copy-env.enabled false
rm "$custom_wt/.env"
git -C "$custom_wt" -c core.hooksPath=/dev/null hook run --ignore-missing post-checkout -- old new 1
[ ! -e "$custom_wt/.env" ] || fail 'ignored explicit opt-out'
git -C "$repo" config --unset hook.dotfiles-copy-env.enabled
git -C "$repo" config --unset core.hooksPath
echo 'PASS: arbitrary absolute hooksPath and repository configuration remain usable'

separate="$scratch/separate repo"
git init -q --separate-git-dir="$scratch/git metadata" "$separate"
git -C "$separate" config user.name Test
git -C "$separate" config user.email test@example.invalid
git -C "$separate" commit --allow-empty -qm initial
printf 'TEST_ENV=separate\n' > "$separate/.env"
printf 'UNRELATED=metadata\n' > "$scratch/git metadata/.env"
git -C "$separate" worktree add -qb separate "$scratch/separate worktree"
[ ! -e "$scratch/separate worktree/.env" ] || fail 'copied from Git metadata'
echo 'PASS: separate Git directories are safely skipped'
echo 'All Git hook tests passed'
