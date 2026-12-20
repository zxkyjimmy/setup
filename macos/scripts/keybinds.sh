#!/usr/bin/env zsh
set -euo pipefail

defaults write -g NSUserKeyEquivalents -dict-add \
  "Center" '^~c' \
  "Fill" $'^~\uF700' \
  "Return to Previous Size" $'^~\uF701'
