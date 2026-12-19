#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"

# Load mise-managed tools into the current shell.
eval "$(mise env -s bash)"

# General software engineering
npx --yes skills@latest add mattpocock/skills \
  --global \
  --agent claude-code codex antigravity-cli \
  --skill '*' \
  --yes

# Herdr
npx --yes skills@latest add herdrdev/herdr \
  --global \
  --agent claude-code codex antigravity-cli \
  --skill herdr \
  --yes
