# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Personal dotfiles repo cloned to `~/.dotfiles`. Manages zsh shell configuration, AI tool configuration (Claude Code, Cursor), and system setup documentation. The shell config is modular — `.zshrc` is a thin entry point that sources files from `~/` (not from the repo directory; `install.sh` copies them there).

## Laptop setup

When asked to set up or restore a laptop, use these documents as the setup checklist, in numbered order. Read the relevant entries before acting; the files cover multiple operating systems and contain dated installation snapshots.

| Document | Purpose |
|----------|---------|
| [1-os.md](1-os.md) | OS installation, disk layout, and OS-specific troubleshooting |
| [2-apps.md](2-apps.md) | Applications, development tools, runtimes, and package-manager setup |
| [3-settings.md](3-settings.md) | macOS preferences, shortcuts, login items, and application configuration |
| [4-skills.md](4-skills.md) | Agent skills, installation mechanisms, and fresh-machine prerequisites |
| [5-MCP.md](5-MCP.md) | Harness-native MCP servers, account connectors, and the Composio gateway |
| [README.md](README.md) | Dotfiles installation, Git hook setup, AI configuration backup/restore, and secret locations |

Inspect the target laptop first and apply the entries relevant to its OS and requested scope. Install prerequisites before dependent tools (notably Node and `uv` before the skills that need them). For MCP setup, follow `5-MCP.md`: harness-native servers first, then the Composio gateway.

Check current official installation instructions before executing dated commands. Treat historical "installed" notes and checkboxes as inventory hints; verify each item on the target machine. Review backup configs for stale paths and preserve existing local configuration when restoring. Restore secrets from the user's secure source using `.env.example` as the template.

Work through one setup stage at a time, reporting what was verified, installed, skipped, or blocked. Continue independent setup when an item needs a manual login or other user action, and list the remaining steps at handoff.

## Shell architecture

```
.zshrc                    → Entry point; sources everything below
  .terminal_tool.sh       → Oh-My-Zsh, zinit plugin manager, Powerlevel10k prompt, history, completions, keybindings
  .path_declarations.sh   → PATH, pyenv, rbenv, nvm, sdkman, brew, Android SDK, Rust, pnpm
  .function_declarations.sh → Custom functions and aliases (git helpers, dotfile management, portkill, etc.)
  .invocations.sh         → Calls nvm_setup, copyAndPaste, setupEditorShortcut
  .env                    → API keys (not tracked; see .env.example for structure)
```

## Install

```
source ~/.dotfiles/install.sh   # copies shell files to ~/ and reloads
```

`install.sh` copies files to home directory. After editing any shell file in the repo, run `dot_refresh` (defined in `.function_declarations.sh`) to re-install and reload.

## Key dotfile commands

| Command | Purpose |
|---------|---------|
| `dot_refresh` | Re-copy all dotfiles to `~/` and reload |
| `dot_status` | List dotfiles present in `~/` |
| `dot_remove` | Remove dotfiles from `~/` |
| `dot_test` | Verify `jp` (jump) command and completions work |
| `dot_speed` | Time how long `.zshrc` takes to source |

## Claude Code config

- `.claude/settings.local.json` — project-level permissions and MCP server settings
- `claude_desktop_config.json` — reference copy of the Claude Desktop config (Docker MCPs, etc.)
- `.mcp.json` — MCP server definitions (currently `comet-bridge`)
- `claude-setup-files/` — Claude Desktop agent configs (`.claude/` subdir for agents)
- `openclaw/` — OpenClaw configuration files and defaults

## Other notable files

- `.finicky.ts` — Browser routing rules (Finicky app). Routes x.com → xcancel.com, bsky.app → Comet browser
- `.gitconfig` — Global git config (user, editor=code, aliases, autoSetupRemote)
- `prompts.md` — Personal coding preferences (TypeScript/Effect, UI libraries, Docker)
- `SKILLS/` — Custom Claude Code skills (currently hackathon-prep)
- `.ssh/config` — SSH configuration

## Git helpers (from `.function_declarations.sh`)

- `mkpr [base] [compare]` — Open browser to create a GitHub PR. Defaults configured via `git config --local mkpr.baseBranch` / `mkpr.compareBranch`
- `gup [base]` — Pull latest from base branch and merge into current
- `gplo <branch>` — Fetch and update a non-current branch from origin
- `gcan` — `git commit --amend --no-edit`
- `gsave` / `gload` — Named git stash save/apply with autocomplete
- `ghcc` — Copy GitHub commit URL (not tree URL) to clipboard
