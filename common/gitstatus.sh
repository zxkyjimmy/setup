#!/usr/bin/env bash
set -euo pipefail

export GIT_CONFIG_GLOBAL=/dev/null

rm -rf gitstatus
git clone --depth=1 https://github.com/simnalamburt/gitstatus.git

cd gitstatus

build_log="$(mktemp)"
trap 'rm -f "$build_log"' EXIT

if ! ./build -w >"$build_log" 2>&1; then
  cat "$build_log" >&2
  exit 1
fi

install -d "$HOME/.local/bin"
install -m 755 usrbin/gitstatusd "$HOME/.local/bin/gitstatusd"
