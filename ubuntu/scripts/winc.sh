#!/usr/bin/env bash
set -euo pipefail

curl -fLO https://winc.si/releases/Winc-0.4.0-linux-x64.deb
sudo apt install ./Winc-0.4.0-linux-x64.deb
