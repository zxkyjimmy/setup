#!/usr/bin/env bash
set -euo pipefail

export GIT_CONFIG_GLOBAL=/dev/null

rm -rf gitstatus
git clone --depth=1 https://github.com/simnalamburt/gitstatus.git

cd gitstatus
./build -w

install -d "$HOME/.local/bin"
install -m 755 usrbin/gitstatusd "$HOME/.local/bin/gitstatusd"
