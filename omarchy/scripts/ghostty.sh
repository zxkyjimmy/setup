#!/usr/bin/env bash
set -euo pipefail

omarchy install terminal ghostty
omarchy default terminal ghostty
sudo pacman -S --needed --noconfirm ghostty-terminfo
