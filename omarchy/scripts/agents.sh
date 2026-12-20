#!/usr/bin/env bash
set -euo pipefail

# Install
sudo pacman -S --needed --noconfirm claude-code openai-codex antigravity-cli
omarchy install ai cli claude
omarchy install ai cli codex
omarchy install ai cli agy

# Default
omarchy default agent --select claude
