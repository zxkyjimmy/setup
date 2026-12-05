#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
source ../lib/steps.sh

info "Set locale"
sudo locale-gen en_US.UTF-8
sudo locale-gen zh_TW.UTF-8
export LC_ALL=en_US.UTF-8

run_step "APT packages" scripts/apt.sh
run_step "Change default shell" sudo chsh -s /usr/bin/zsh ${USER}
run_step "Install chezmoi" scripts/chezmoi.sh
run_step "ssh key generate" ../common/ssh.sh
run_step "Set Time Zone" sudo timedatectl set-timezone Asia/Taipei
if [ "$XDG_CURRENT_DESKTOP" = "ubuntu:GNOME" ]; then
  run_step "Install Nerd Fonts" scripts/font.sh
  run_step "Setting Desktop keybindings" scripts/keybinds.sh
fi
run_step "Install Miniconda3" scripts/conda.sh

gpu=$(lspci | grep -i '.* vga .* nvidia .*' || echo "")
shopt -s nocasematch
if [[ $gpu == *' nvidia '* ]]; then
  run_step "Install CUDA and nvidia-container-toolkit" \
    scripts/cuda.sh
fi
shopt -u nocasematch

run_step "Install uv" ../common/uv.sh
run_step "Install rustup" ../common/rustup.sh
export PATH="$HOME/.cargo/bin:$PATH"
run_step "Install tools by cargo" cargo install --locked tlrc tree-sitter-cli
run_step "Install mise" ../common/mise.sh
run_step "Install herdr" scripts/herdr.sh
run_step "Install neovim" scripts/neovim.sh
run_step "Install yazi" scripts/yazi.sh

run_step "Install Ghostty" scripts/ghostty.sh
run_step "Install VS Code" scripts/vscode.sh
run_step "Install Claude Code" ../common/agent/claude.sh
run_step "Install Codex" ../common/agent/codex.sh
run_step "Install Antigravity" ../common/agent/antigravity.sh
run_step "Setting AI agent attribution" ../common/agent/ai-attribution.sh
run_step "Install skills" ../common/agent/skills.sh
run_step "Install plugins" ../common/agent/plugins.sh
run_step "Install Rex" scripts/rex.sh

# Generated completions by ${ZDOTDIR:-$HOME}/.completions.zsh
# run_step "Install Zsh Completion" ../common/zsh-completion.sh

ip=$(curl https://ipinfo.io/ip)
echo $ip
if [ ${ip:0:11} == "140.109.135" ]; then
  # curl https://myspace.sinica.edu.tw/public.php\?service\=files\&t\=9ZJ7YsQvGLRIFeRwcBDC9SjmzQYpIqMbH1otGg8e50kw2Y6Wbp3F5wx6sv1-A3xB -o xensor.sh
  run_step "Install xensor" sudo bash scripts/xensor.sh -f
fi

info "stop cups-browsed"
sudo systemctl stop cups-browsed.service
sudo systemctl disable cups-browsed.service

info "clean up"
sudo apt update
sudo apt upgrade -y
sudo apt autoremove --purge -y
sudo apt autoclean

printf '\n🎉 Ubuntu setup completed!\n'
