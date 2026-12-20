#!/usr/bin/env bash
set -euo pipefail

sudo pacman -S --needed --noconfirm openssh
sudo ssh-keygen -A
sudo sshd -t
sudo systemctl enable --now sshd
sudo systemctl reload sshd
