#!/usr/bin/env zsh
set -euo pipefail

if ! command -v brew &>/dev/null; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

casks=(
  microsoft-auto-update
  microsoft-word
  microsoft-excel
  microsoft-powerpoint
  windows-app
)

# Download all casks concurrently
brew fetch --cask --retry "${casks[@]}"

# Install all casks in a single invocation
if ! brew install --cask "${casks[@]}"; then
  sleep 15

  # Retry missing casks individually
  for cask in "${casks[@]}"; do
    if ! brew list --cask "$cask" &>/dev/null; then
      brew install --cask "$cask"
    fi
  done
fi
