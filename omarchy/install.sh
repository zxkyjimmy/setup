#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
source ../lib/steps.sh

# Pacman install all packages
file="packages.txt"
mapfile -t packages < <(
  sed -e 's/#.*$//' \
    -e 's/^[[:space:]]*//' \
    -e 's/[[:space:]]*$//' \
    -e '/^$/d' \
    "$file"
)
run_step "Install all packages" sudo pacman -S --needed --noconfirm "${packages[@]}"

# ssh
run_step "Install ssh server" scripts/ssh.sh

# zsh
run_step "Change default shell" sudo chsh -s /usr/bin/zsh ${USER}

# chezmoi
run_step "Remove existing config" rm -rf ~/.config/ghostty/config ~/.config/nvim
run_step "Apply chezmoi" chezmoi init zxkyjimmy --apply --force

# gitstatus for SHA-256
run_step "Install gitstatus" ../common/gitstatus.sh

# leaf
run_step "Install leaf" ../common/leaf.sh

# pre-commit
run_step "Install pre-commit" uv tool install pre-commit

# Astral tools
run_step "Install ty" uv tool install ty
run_step "Install ruff" uv tool install ruff

# Install nvitop if an NVIDIA GPU is present
if omarchy-hw-nvidia; then
  run_step "Install nvitop" uv tool install nvitop
fi

# mise install tools
run_step "Install mise tools" mise install

# AI agents
run_step "Install AI agents" scripts/agents.sh
run_step "Setting AI agent attribution" ../common/agent/ai-attribution.sh
run_step "Install skills" ../common/agent/skills.sh
run_step "Install plugins" ../common/agent/plugins.sh

# Ghostty
run_step "Install Ghostty" scripts/ghostty.sh

# VS Code
run_step "Install VS Code" omarchy install editor vscode

# Rex server
run_step "Install Rex" ../ubuntu/scripts/rex.sh

# Xensor
ip=$(curl https://ipinfo.io/ip)
echo $ip
if [ ${ip:0:11} == "140.109.135" ]; then
  # curl https://myspace.sinica.edu.tw/public.php\?service\=files\&t\=9ZJ7YsQvGLRIFeRwcBDC9SjmzQYpIqMbH1otGg8e50kw2Y6Wbp3F5wx6sv1-A3xB -o xensor.sh
  run_step "Install xensor" sudo bash ../ubuntu/scripts/xensor.sh -f
fi

# Passwordless login
run_step "No autologin" sudo omarchy system login --no-autologin
run_step "Passwordless login" sudo omarchy-setup-security-passwordless-login always
