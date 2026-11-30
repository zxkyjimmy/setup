#!/usr/bin/env bash
set -euo pipefail

[ -d ~/.ssh ] || mkdir ~/.ssh
ssh-keygen -t ed25519 -a 100 -f ~/.ssh/id_ed25519 -q -N "" <<< y
echo "" # newline
