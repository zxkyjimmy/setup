#!/usr/bin/env bash
set -euo pipefail

curl -fsSL https://mise.run | sh

# Install tools defined in mise config
export PATH="$HOME/.local/bin:$PATH"
mise install
