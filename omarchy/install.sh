#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
source ../lib/steps.sh

# ssh
sudo pacman -S --needed --noconfirm openssh
sudo ssh-keygen -A
sudo sshd -t
sudo systemctl enable --now sshd
sudo systemctl reload sshd

# Ghostty
omarchy install terminal ghostty
omarchy default terminal ghostty

# Font
sudo pacman -S --needed --noconfirm \
  ttf-cascadia-code-nerd \
  ttf-sourcecodepro-nerd \
  otf-monaspace-nerd \
  ttf-meslo-nerd \
  ttf-annotationmono-nerd

# Xensor
ip=$(curl https://ipinfo.io/ip)
echo $ip
if [ ${ip:0:11} == "140.109.135" ]; then
  # curl https://myspace.sinica.edu.tw/public.php\?service\=files\&t\=9ZJ7YsQvGLRIFeRwcBDC9SjmzQYpIqMbH1otGg8e50kw2Y6Wbp3F5wx6sv1-A3xB -o xensor.sh
  run_step "Install xensor" sudo bash ../ubuntu/scripts/xensor.sh -f
fi
