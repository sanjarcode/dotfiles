#!/usr/bin/env sh

# CUSTOM Aliases #####################

## https://apple.stackexchange.com/a/343629/458488
alias afk="osascript -e 'tell application \"System Events\" to keystroke \"q\" using {command down,control down}'"

alias ocr='/Applications/OwlOCR.app/Contents/MacOS/OwlOCR --cli '

# git — see ~/.dotfiles/.git_aliases.sh
source ~/.dotfiles/.git_aliases.sh

# CUSTOM Functions #####################

# Git 2.54+ config hooks run alongside repository hook scripts, including Husky.
function git_hooks_setup() {
    local hooks_dir="$HOME/.dotfiles/git_hooks"
    local hooks_config="$hooks_dir/config"
    if [[ ! -x "$hooks_dir/copy-env" || ! -f "$hooks_config" ]]; then
        echo "Git hooks missing or not executable: $hooks_dir" >&2
        return 1
    fi
    # Probe the feature rather than assuming all installed Git versions have it.
    if ! command git -c hook.dotfiles-capability.event=post-checkout \
        -c hook.dotfiles-capability.command=true hook list post-checkout >/dev/null 2>&1; then
        echo "git_hooks_setup requires Git 2.54+ with configuration-based hooks." >&2
        return 1
    fi
    # Set only this include, deduplicating it and preserving unrelated includes.
    command git config set --global --all --fixed-value --value="$hooks_config" \
        include.path "$hooks_config" || return
    echo "Global Git hooks enabled via $hooks_config"
    echo "The .env copy hook runs alongside repository hooks, including custom hooksPath settings."
}

poweroff() {
  osascript -e 'tell app "System Events" to shut down'
}

# Run gh as the GitHub account that owns the current repo, instead of gh's
# single global active account. Work repos set github.user via the includeIf
# rule in ~/.gitconfig; everything else falls back to the global user.github.
gh() {
    # `gh auth ...` must see the real global state, and an explicit GH_TOKEN wins.
    if [[ "$1" == "auth" || -n "$GH_TOKEN" ]]; then
        command gh "$@"
        return
    fi

    local account token
    account=$(command git config --get github.user 2>/dev/null)
    if [[ -z "$account" ]]; then
        account=$(command git config --get user.github 2>/dev/null)
    fi

    if [[ -n "$account" ]]; then
        token=$(command gh auth token -u "$account" 2>/dev/null)
    fi

    if [[ -n "$token" ]]; then
        GH_TOKEN="$token" command gh "$@"
    else
        command gh "$@"
    fi
}

# print (-s option) or navigate to Git repo root, current location or specified one
function groot {
    local show=
    local path=

    # Parse command line options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -s)
                show=true
                shift
                ;;
            *)
                path="$1"
                shift
                ;;
        esac
    done

    # If no path is specified, use the current directory
    if [[ -z "$path" ]]; then
        path="."
    fi

    # Get the Git root directory and either change to it or print it
    local dir="$(cd "$path" && git rev-parse --show-toplevel 2>/dev/null)"
    if [[ -n "$dir" ]]; then
        dir="$(echo "$dir" | tr -d '\n')"
        if [[ -n "$show" ]]; then
            echo "$dir"
        else
            cd "$dir" || return
        fi
    else
        echo "Not inside a Git repository" >&2
        return 1
    fi
}

#advanced grep - works for images and pdfs too
function advgrep() {
    grep "$1" -ri -I # text files
    pdfgrep "$1" -ri # PDFs

    # images
    GRAY='\033[1;32m'
    NC='\033[0m' # No Color
    for file in $(find . -name '*.*g'); do
        tesseract "$file" stdout 2>/dev/null | grep "$1" -i && echo -e "${GRAY}$file${NC}\n"
    done
}

# CLI clipboard copy, paste
# Usage: `someCommand | c` copies the output to the clipboard
# Examples: `ls | c`, `cat someFile.txt | c`, `cat someFile.txt | grep 'hello' | c`
function copyAndPaste() {
    if command -v xclip &> /dev/null
    then
        alias c="xclip -selection clipboard"
        alias v="xclip -o -selection clipboard"
        # echo "xclip exists"
        return
    fi

    if command -v pbcopy &> /dev/null
    then
        alias c="cat | pbcopy"
        alias p="pbpaste"
        # echo "pbcopy exists"
        return
    fi
}

function setupEditorShortcut() {
    if command -v code &> /dev/null
    then
        alias edit="code"
        return
    fi

    if command -v cursor &> /dev/null
    then
        alias edit="cursor"
        return
    fi
}

# kill process at port
# Usage:
# `portkill 3000`
# `portkill 8301 8302` (multiple arguments supported)
portkill() {
    for port in "$@"; do
        pids=$(lsof -ti tcp:"$port")
        if [ -n "$pids" ]; then
            echo "Killing process using port $port"
            echo "$pids" | xargs kill
        else
            echo "No processes found using port $port."
        fi
    done
}

# print total number of lines in files at path and all descendants
function countLines() {
    find "$1" -type f -exec wc -l {} + | awk '{total += $1} END{print total}'
}


# make shorter aliases for `jump`

function getmark {
    echo $(realpath "$MARKPATH/$1") || echo "No such mark: $1"
}
compctl -K _completemarks getmark

alias jp="jump"
alias mk="mark"
alias um="unmark"
alias mks="marks"
alias gm="getmark"

dot_file_setup () {
    brew install fzf zoxide pdfgrep ack
}

function nvm_setup {
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

    # enable global 3rd party modules import - added by me
    # CommonJS syntax works, ESM gives error (partially)
    if [ -n "$NVM_BIN" ]; then
        export NODE_PATH="${NVM_BIN/bin/lib/node_modules}"
        export PATH="$PATH:$NODE_PATH"
    else
        ___MYNODEPATH=$(npm root -g 2> /dev/null)
        if [ -n "___MYNODEPATH" ]; then
            export NODE_PATH=$___MYNODEPATH
            export PATH="$PATH:$NODE_PATH"
        fi
    fi
}

function dot_remove {
    rm ~/.zshrc
    rm ~/.terminal_tool.sh
    rm ~/.path_declarations.sh
    rm ~/.function_declarations.sh
    rm ~/.invocations.sh
    rm ~/.zshrc_omz
    ls ~/.env

    echo "\nAll dot files removed"
}

function dot_status {
    ls ~/.zshrc
    ls ~/.terminal_tool.sh
    ls ~/.path_declarations.sh
    ls ~/.function_declarations.sh
    ls ~/.invocations.sh
    ls ~/.zshrc_omz
    ls ~/.env

    echo "\nChecked dot files"
}

function dot_reload {
    source ~/.zshrc
}

function dot_refresh {
    dot_remove
    source ~/.dotfiles/install.sh
}

# Tests that the jp (jump) command and its auto completions work.
# Shell startup optimizations have broken completions before, so this
# verifies the jump plugin is loaded and shell completion is intact.
function dot_test {
    echo "Testing jp (jump) command..."
    if ! type jp &>/dev/null; then
        echo "FAIL: jp command not found"
        return 1
    fi
    echo "OK: jp is available"

    if ! type jump &>/dev/null; then
        echo "FAIL: jump command not found (jp alias target)"
        return 1
    fi
    echo "OK: jump is available"

    echo "dot_test passed"
}

# Sources .zshrc and reports the time taken.
# Run after making dotfile changes to verify startup performance.
function dot_speed {
    echo "Timing .zshrc source..."
    local start=$(python3 -c "import time; print(time.time())")
    zsh -c "source ~/.zshrc" 2>/dev/null
    local end=$(python3 -c "import time; print(time.time())")
    local ms=$(python3 -c "print(f'{($end-$start)*1000:.0f}')")
    echo "Sourced .zshrc in ${ms}ms"
}

# debugging
function oslog() {
  local message="$1"
  local title="${2:-ulog}"

  if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    osascript -e "display notification \"$message\" with title \"$title\" sound name \"Pop\""
  else
    # Linux/Unix - try xcowsay
    xcowsay "$message"
  fi
}

# dial on android
function dial() {
  local number="$1"
  adb shell am start -a android.intent.action.CALL -d tel:"$number"
}

# start android emulator (first AVD), idempotent — no-op if already running
phone() {
  if pgrep -f 'qemu-system' > /dev/null 2>&1; then
    echo "Emulator already running"
    return
  fi
  local first_avd
  first_avd=$(emulator -list-avds | tail -n 1)
  if [ -z "$first_avd" ]; then
    echo "No AVDs found" >&2
    return 1
  fi
  emulator -avd "$first_avd" &
}


export PATH="$HOME/.local/bin:$PATH" # for rails-new https://github.com/rails/rails-new
export PATH=/opt/local/bin:/opt/local/sbin:$PATH # macports

# have written a simpler version using my own for now
# function shell2http_server() {
#     # JSON + CORS (works), http://locahost:8080/exec
#     shell2http -cgi /exec 'echo "Access-Control-Allow-Origin: *"; echo "Content-Type: application/javascript\n"; echo "{\"message\": \"works\"}"'

#     # FORM (for query params), http://locahost:8080/exec?command=ls
#     shell2http -form /exec 'zsh -c "$v_command"'

#     # json + cors + sh works
#     shell2http -cgi /exec 'echo "Access-Control-Allow-Origin: *"; echo "Content-Type: application/javascript\n"; echo "{\"message\": \"works\"}"; zsh -c "source ~/.zshrc && oslog hello"'

#     # json + cors + sh + query params
#     shell2http -cgi /exec 'echo "Access-Control-Allow-Origin: *"; echo "Content-Type: application/javascript\n"; echo "{\"message\": \"works\"}"; zsh -c "source ~/.zshrc && $v_command"'
# }
alias activate="source .venv/bin/activate" # python venv activate
create_env() {
    if [ -d ".venv" ]; then
        echo ".venv already exists. To recreate, delete the folder first."
        return
    fi
    echo "Creating venv virtual environment..."
    python3 -m venv .venv
    source .venv/bin/activate
    pip install --upgrade pip
    echo "Virtual environment created and activated."
}
install_keys() {
    echo "Installing .env from dotfiles..."
    if [ -f "$DOT_PATH/.env" ]; then
        cp "$DOT_PATH/.env" .env
        echo ".env installed"
        return
    else
        echo ".env not found"
    fi
}
alias cenv="create_env" # python venv deactivate

# ---- Safe auto-naming zip override ----
zip() {
  # CASE: zip <folder>  (1 arg, and it's a directory)
  if [ $# -eq 1 ] && [ -d "$1" ]; then
    local base="${1%/}"
    command zip -r "${base}.zip" "$base"
    return
  fi

  # CASE: explicit archive name or any flags → passthrough
  if [[ "$1" == *.zip ]] || [[ "$1" == -* ]]; then
    command zip "$@"
    return
  fi

  # CASE: multiple args → behave normally, not our problem
  command zip "$@"
}


# ---- Safe auto-folder unzip override ----
unzip() {
  # If user explicitly passed -d, respect it and passthrough
  for arg in "$@"; do
    if [[ "$arg" == "-d" ]]; then
      command unzip "$@"
      return
    fi
  done

  # CASE: unzip <file.zip>  (1 arg, ends with .zip)
  if [ $# -eq 1 ] && [[ "$1" == *.zip ]]; then
    local file="$1"
    local base="${file%.zip}"
    mkdir -p "$base"
    command unzip -q "$file" -d "$base"
    return
  fi

  # DEFAULT passthrough
  command unzip "$@"
}

# solves `claude` command acting as if its unauthenticated on ssh
claude() {
  if [ -n "$SSH_CONNECTION" ] && [ -z "$KEYCHAIN_UNLOCKED" ]; then
    security unlock-keychain ~/Library/Keychains/login.keychain-db
    export KEYCHAIN_UNLOCKED=true
  fi
  command claude "$@"
}

# Run this when you hit the Claude limit
env_deepseek() {
  if [ -z "$DEEPSEEK_API_KEY" ] || [ "${#DEEPSEEK_API_KEY}" -le 10 ]; then
    echo "DEEPSEEK_API_KEY not configured" >&2
    return 1
  fi

  export ANTHROPIC_BASE_URL=https://api.deepseek.com/anthropic
  export ANTHROPIC_AUTH_TOKEN="$DEEPSEEK_API_KEY"
  export ANTHROPIC_MODEL=deepseek-v4-flash
  export ANTHROPIC_DEFAULT_OPUS_MODEL=deepseek-v4-pro[1m]
  export ANTHROPIC_DEFAULT_SONNET_MODEL=deepseek-v4-flash
  export ANTHROPIC_DEFAULT_HAIKU_MODEL=deepseek-v4-flash
  export CLAUDE_CODE_SUBAGENT_MODEL=deepseek-v4-flash
  export CLAUDE_CODE_EFFORT_LEVEL=max
}

# Run this for long running tasks, and when subagents are being used
env_openrouter() {
  if [ -z "$OPENROUTER_API_KEY" ] || [ "${#OPENROUTER_API_KEY}" -le 10 ]; then
    echo "OPENROUTER_API_KEY not configured" >&2
    return 1
  fi

  export ANTHROPIC_BASE_URL=https://openrouter.ai/api/v1/anthropic
  export ANTHROPIC_AUTH_TOKEN="$OPENROUTER_API_KEY"
  export ANTHROPIC_MODEL=deepseek/deepseek-v4-flash
  export ANTHROPIC_DEFAULT_OPUS_MODEL=deepseek/deepseek-v4-pro
  export ANTHROPIC_DEFAULT_SONNET_MODEL=deepseek/deepseek-v4-flash
  export ANTHROPIC_DEFAULT_HAIKU_MODEL=deepseek/deepseek-v4-flash
  export CLAUDE_CODE_SUBAGENT_MODEL=deepseek/deepseek-v4-flash
  export CLAUDE_CODE_EFFORT_LEVEL=max
}

# ==============================================================================
# Function: hydrate_env
# Description: Hydrates variable placeholders ($VAR or ${VAR}) in a template file
#              using key-value pairs from an .env file.
#
# Features:
#   - Isolates environment using `env -i` so pre-existing shell variables do NOT
#     pollute or override values from the selected .env file.
#   - Outputs hydrated template first, then reports any unmapped template variables
#     to stderr and exits with status code 1 (failing pipe/script operations).
#   - Leaves no side effects or stray variables in your current shell session.
#
# Usage:
#   hydrate_env <template_file> [--env <env_file>]
#
# Examples:
#   hydrate_env CLAUDE_PREFERENCES.md
#   hydrate_env prompt.template.md --env .env.local > prompt.md
#   hydrate_env template.txt --env=.env.example || echo "Hydration failed!"
# ==============================================================================
hydrate_env() {
  local template_file=""
  local env_file=".env"

  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --env)
        if [[ -n "$2" && "$2" != --* ]]; then
          env_file="$2"
          shift 2
        else
          echo "Error: --env requires a non-empty file path argument." >&2
          return 1
        fi
        ;;
      --env=*)
        env_file="${1#*=}"
        shift
        ;;
      -*)
        echo "Error: Unknown option '$1'" >&2
        return 1
        ;;
      *)
        if [[ -z "$template_file" ]]; then
          template_file="$1"
        else
          echo "Error: Multiple positional template files provided ('$1')." >&2
          return 1
        fi
        shift
        ;;
    esac
  done

  # Validation checks
  if [[ -z "$template_file" ]]; then
    echo "Usage: hydrate_env <template_file> [--env <env_file>]" >&2
    return 1
  fi

  if [[ ! -f "$template_file" ]]; then
    echo "Error: Template file '$template_file' not found." >&2
    return 1
  fi

  if [[ ! -f "$env_file" ]]; then
    echo "Error: Env file '$env_file' not found." >&2
    return 1
  fi

  # Execute inside an isolated, empty environment (env -i)
  env -i PATH="$PATH" bash -c '
    set -a
    source "$1"
    set +a

    # 1. Perform hydration first
    output=$(envsubst < "$2")
    echo "$output"

    # 2. Extract variables required by template safely
    req_vars=$(envsubst -v "" < "$2" 2>/dev/null | sort -u)

    # 3. Check for missing template variables after hydration
    if [[ -n "$req_vars" ]]; then
      missing=$(comm -23 <(echo "$req_vars") <(compgen -v | sort -u))

      if [[ -n "$missing" ]]; then
        echo "[Error] The following template variables were not found in $1:" >&2
        echo "$missing" | sed "s/^/  - /" >&2
        exit 1
      fi
    fi
  ' _ "$env_file" "$template_file"
}


# Safe .env <-> env_encrypted workflow.
# .env is the editable plaintext source of truth and should be gitignored.
# env_encrypted is the encrypted artifact that can be committed.
_env_age_require_age() {
  if command -v age >/dev/null 2>&1; then
    return 0
  fi

  echo "Error: 'age' is not installed." >&2
  if command -v brew >/dev/null 2>&1; then
    echo "Install it with: brew install age" >&2
  elif command -v apt >/dev/null 2>&1; then
    echo "Install it with: sudo apt install age" >&2
  else
    echo "Install age from: https://age-encryption.org" >&2
  fi
  return 1
}

_env_age_run_with_password() {
  # age only accepts passphrases from a terminal, so automate that terminal exchange.
  local mode password output input
  mode="$1"
  password="$2"
  output="$3"
  input="$4"

  if ! command -v expect >/dev/null 2>&1; then
    echo "Error: 'expect' is required to pass the age password non-interactively." >&2
    return 1
  fi

  DOTFILES_ENV_AGE_MODE="$mode" \
    DOTFILES_ENV_AGE_PASSWORD="$password" \
    DOTFILES_ENV_AGE_OUTPUT="$output" \
    DOTFILES_ENV_AGE_INPUT="$input" \
    expect -c '
      log_user 0
      set timeout -1
      set mode $env(DOTFILES_ENV_AGE_MODE)
      set password $env(DOTFILES_ENV_AGE_PASSWORD)
      set output $env(DOTFILES_ENV_AGE_OUTPUT)
      set input $env(DOTFILES_ENV_AGE_INPUT)
      unset env(DOTFILES_ENV_AGE_MODE)
      unset env(DOTFILES_ENV_AGE_PASSWORD)
      unset env(DOTFILES_ENV_AGE_OUTPUT)
      unset env(DOTFILES_ENV_AGE_INPUT)

      if {$mode eq "encrypt"} {
        spawn age -p -o $output $input
        expect -re {Enter passphrase.*:}
        send -- "$password\r"
        expect -re {Confirm passphrase:}
        send -- "$password\r"
      } else {
        spawn age -d -o $output $input
        expect -re {Enter passphrase.*:}
        send -- "$password\r"
      }

      expect eof
      set result [wait]
      exit [lindex $result 3]
    '
}

encrypt_env() {
  _env_age_require_age || return 1

  if [ "$#" -ne 1 ] || [ -z "$1" ]; then
    echo "Usage: encrypt_env PASSWORD" >&2
    return 1
  fi

  if [ ! -f .env ]; then
    echo "Error: .env not found. Nothing to encrypt." >&2
    return 1
  fi

  local password existing_plain_tmp encrypted_tmp
  password="$1"
  existing_plain_tmp="env_encrypted.plain.tmp.$$"
  encrypted_tmp="env_encrypted.tmp.$$"
  rm -f "$existing_plain_tmp" "$encrypted_tmp"

  if [ -f env_encrypted ]; then
    if ! _env_age_run_with_password decrypt "$password" "$existing_plain_tmp" env_encrypted; then
      rm -f "$existing_plain_tmp"
      echo "Could not decrypt existing env_encrypted; it was left unchanged." >&2
      return 1
    fi

    if cmp -s .env "$existing_plain_tmp"; then
      rm -f "$existing_plain_tmp"
      echo "No changes detected in .env; env_encrypted is already up to date."
      return 0
    fi

    rm -f "$existing_plain_tmp"
    echo "Detected changes in .env. Encrypting the latest contents..."
  else
    echo "Creating env_encrypted from current .env..."
  fi

  if ! _env_age_run_with_password encrypt "$password" "$encrypted_tmp" .env; then
    rm -f "$encrypted_tmp"
    echo "Encryption failed; existing env_encrypted was left unchanged." >&2
    return 1
  fi

  mv "$encrypted_tmp" env_encrypted
  echo "Encrypted latest .env -> env_encrypted."
}

decrypt_env() {
  _env_age_require_age || return 1

  if [ "$#" -ne 1 ] || [ -z "$1" ]; then
    echo "Usage: decrypt_env PASSWORD" >&2
    return 1
  fi

  if [ ! -f env_encrypted ]; then
    echo "Error: env_encrypted not found. Nothing to decrypt." >&2
    return 1
  fi

  local password tmp
  password="$1"
  tmp=".env.tmp.$$"
  rm -f "$tmp"

  if ! _env_age_run_with_password decrypt "$password" "$tmp" env_encrypted; then
    rm -f "$tmp"
    echo "Decryption failed / password wrong; existing .env was left unchanged." >&2
    return 1
  fi

  if [ -f .env ]; then
    if cmp -s "$tmp" .env; then
      rm -f "$tmp"
      echo ".env already matches env_encrypted; nothing changed."
      return 0
    fi

    echo "Decrypted env_encrypted differs from the current .env; overwriting .env."
  else
    echo "Creating .env from env_encrypted..."
  fi

  mv "$tmp" .env
  echo "Decrypted env_encrypted -> .env."
}

## TIME_TAKEN start
_time_taken_paths() {
  emulate -L zsh

  typeset -g TIME_TAKEN_ZSHRC="$HOME/.zshrc"
  typeset -g TIME_TAKEN_BACKUP="${TIME_TAKEN_ZSHRC}.time_taken_backup"
  typeset -g TIME_TAKEN_TARGET="$HOME/.dotfiles/.zshrc"
  typeset -g TIME_TAKEN_MARKER="# time_taken benchmark shell"
}

_time_taken_require_active() {
  emulate -L zsh

  _time_taken_paths

  if [[ ! -f "$TIME_TAKEN_BACKUP" ]]; then
    echo "Shell startup benchmarking is not active. Run time_taken_start first." >&2
    return 1
  fi

  if [[ ! -f "$TIME_TAKEN_TARGET" ]]; then
    echo "Benchmark target does not exist: $TIME_TAKEN_TARGET" >&2
    return 1
  fi

  local first_line
  if [[ ! -f "$TIME_TAKEN_ZSHRC" ]] || ! IFS= read -r first_line < "$TIME_TAKEN_ZSHRC" || [[ "$first_line" != "$TIME_TAKEN_MARKER" ]]; then
    echo "Benchmark backup exists, but $TIME_TAKEN_ZSHRC is not the expected minimal file." >&2
    echo "Resolve $TIME_TAKEN_ZSHRC and $TIME_TAKEN_BACKUP manually before continuing." >&2
    return 1
  fi
}

time_taken_start() {
  emulate -L zsh

  _time_taken_paths

  local minimal="${TIME_TAKEN_ZSHRC}.time_taken_minimal.$$"
  local first_line

  if [[ -e "$TIME_TAKEN_BACKUP" ]]; then
    if [[ ! -f "$TIME_TAKEN_ZSHRC" ]] || ! IFS= read -r first_line < "$TIME_TAKEN_ZSHRC" || [[ "$first_line" != "$TIME_TAKEN_MARKER" ]]; then
      echo "Refusing to overwrite $TIME_TAKEN_ZSHRC because $TIME_TAKEN_BACKUP already exists and the active .zshrc is not the benchmark file." >&2
      echo "Resolve the two files manually, then retry." >&2
      return 1
    fi

    echo "Shell startup benchmarking is already active."
    echo "Run time_taken or time_taken_info as often as needed, then run time_taken_end."
    return 0
  fi

  if [[ ! -f "$TIME_TAKEN_ZSHRC" ]]; then
    echo "Cannot prepare benchmark: $TIME_TAKEN_ZSHRC does not exist." >&2
    return 1
  fi

  if ! {
    print -r -- "$TIME_TAKEN_MARKER"
    typeset -f \
      _time_taken_paths \
      _time_taken_require_active \
      time_taken_start \
      time_taken \
      time_taken_info \
      time_taken_end
  } > "$minimal"; then
    command rm -f "$minimal"
    echo "Could not create the temporary benchmark .zshrc." >&2
    return 1
  fi

  if ! command mv "$TIME_TAKEN_ZSHRC" "$TIME_TAKEN_BACKUP"; then
    command rm -f "$minimal"
    echo "Could not rename $TIME_TAKEN_ZSHRC; benchmark setup aborted." >&2
    return 1
  fi

  if ! command mv "$minimal" "$TIME_TAKEN_ZSHRC"; then
    command mv "$TIME_TAKEN_BACKUP" "$TIME_TAKEN_ZSHRC"
    command rm -f "$minimal"
    echo "Could not install the minimal .zshrc; the original was restored." >&2
    return 1
  fi

  echo "Renamed $TIME_TAKEN_ZSHRC to $TIME_TAKEN_BACKUP."
  echo "Installed a minimal $TIME_TAKEN_ZSHRC containing only the benchmark commands."
  echo "Open a new terminal, then run time_taken or time_taken_info as often as needed."
  echo "Run time_taken_end when finished to restore the original .zshrc."
}

time_taken() {
  _time_taken_require_active || return 1

  time (source "$TIME_TAKEN_TARGET")
}

time_taken_info() {
  _time_taken_require_active || return 1

  time (
    zmodload zsh/zprof || return 1
    zprof -c

    source "$TIME_TAKEN_TARGET"
    local source_status=$?

    zprof
    return "$source_status"
  )
}

time_taken_end() {
  emulate -L zsh

  _time_taken_require_active || return 1

  if ! command mv "$TIME_TAKEN_BACKUP" "$TIME_TAKEN_ZSHRC"; then
    echo "Could not restore $TIME_TAKEN_ZSHRC." >&2
    return 1
  fi

  echo "Restored $TIME_TAKEN_ZSHRC."
  echo "Open a new terminal, or run: source $TIME_TAKEN_ZSHRC"
}

## TIME_TAKEN end
