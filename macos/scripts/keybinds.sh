#!/usr/bin/env zsh
set -euo pipefail

defaults write -g NSUserKeyEquivalents -dict-add \
  "Center" '^~c' \
  "Fill" '^~f' \
  "Return to Previous Size" '^~r'
