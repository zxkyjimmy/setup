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

# Install Microsoft applications
if ! brew install --cask "${casks[@]}"; then
  # Microsoft Office installers may fail during the postinstall stage.
  # The licensing postinstall script may fail with:
  #   "Licensing helper: Cannot stop V3; restoring the previous service state"
  # The applications may still be installed fand functional despite the error.
  # Treat these failures as non-fatal to allow the setup process to continue.
  printf '\033[33m⚠ Microsoft cask installation completed with errors.\033[0m\n' >&2
fi

# Delegate updates to Microsoft AutoUpdate
for cask in "${casks[@]}"; do
  if brew list --cask "$cask" &>/dev/null; then
    brew pin --cask "$cask"
  fi
done
