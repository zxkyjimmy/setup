#!/usr/bin/env bash
set -euo pipefail

# Initialize Homebrew on macOS
if [[ "$(uname -s)" == "Darwin" ]]; then
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
fi

export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"

completion_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/site-functions"
mkdir -p "$completion_dir"

# Rustup and Cargo
if command -v rustup >/dev/null 2>&1; then
  rustup completions zsh > "$completion_dir/_rustup"

  # using MenkeTechnologies/zsh-cargo-completion for _cargo
  # rustup completions zsh cargo > "$completion_dir/_cargo"

  # using ohmyzsh plugin by chezmoi for _rustc
fi

# Herdr
if command -v herdr >/dev/null 2>&1; then
  herdr completion zsh > "$completion_dir/_herdr"
fi

# Mise
if command -v mise >/dev/null 2>&1; then
  mise completion zsh > "$completion_dir/_mise"
fi

# Codex
if command -v codex >/dev/null 2>&1; then
  codex completion zsh > "$completion_dir/_codex"
fi
