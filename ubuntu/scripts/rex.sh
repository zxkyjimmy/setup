#!/usr/bin/env bash
set -euo pipefail

# Install Rex
curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh

# Enable the personal Rex server.
rex server install

# Install Rex skills and hooks for AI agents.
rex skill setup
