#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"

# pstack for Claude Code
claude plugin marketplace add cursor/plugins
claude plugin install pstack@cursor-plugins

# pstack for Codex
codex plugin marketplace add michael-denyer/pstack-claude
codex plugin add pstack@pstack-claude
