#!/usr/bin/env zsh
set -euo pipefail

if ! command -v brew &>/dev/null; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

brew install --cask \
  microsoft-auto-update \
  microsoft-word \
  microsoft-excel \
  windows-app \
  microsoft-powerpoint
