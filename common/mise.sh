#!/usr/bin/env bash
set -euo pipefail

curl -fsSL https://mise.run | sh

# Install tools defined in mise config
export PATH="$HOME/.local/bin:$PATH"
mise install

# Generate Zsh completion
completion_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/site-functions"
mkdir -p "$completion_dir"
mise completion zsh > "$completion_dir/_mise"
