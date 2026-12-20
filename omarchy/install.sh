#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
source ../lib/steps.sh

# ssh
run_step "Install ssh server" scripts/ssh.sh

# zsh
run_step "Install zsh" sudo pacman -S --needed --noconfirm zsh omarchy-zsh
run_step "Change default shell" sudo chsh -s /usr/bin/zsh ${USER}

# chezmoi
run_step "Install chezmoi" sudo pacman -S --needed --noconfirm chezmoi
run_step "Remove existing config" rm -rf ~/.config/ghostty/config ~/.config/nvim
run_step "Apply chezmoi" chezmoi init zxkyjimmy --apply --force

# gitstatus for SHA-256
run_step "Install wget" sudo pacman -S --needed --noconfirm wget
run_step "Install gitstatus" ../common/gitstatus.sh

# Ghostty
run_step "Install Ghostty" scripts/ghostty.sh

# AI agents
run_step "Install node by mise" mise install
run_step "Install AI agents" scripts/agents.sh
run_step "Setting AI agent attribution" ../common/agent/ai-attribution.sh
run_step "Install skills" ../common/agent/skills.sh
run_step "Install plugins" ../common/agent/plugins.sh

# Rex server
run_step "Install Rex" ../ubuntu/scripts/rex.sh

# Font
run_step "Install Font" sudo pacman -S --needed --noconfirm \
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

# Passwordless login
run_step "Passwordless login" sudo omarchy-setup-security-passwordless-login always
