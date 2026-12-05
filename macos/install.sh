#!/usr/bin/env zsh
set -euo pipefail

cd "$(dirname "$0")"
source ../lib/steps.sh

info "Install HomeBrew"
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
if [[ $(uname -p) == 'arm' ]]; then
  info "Set Apple Silicon HomeBrew Path"
  # echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' | tee -a ${ZDOTDIR:-$HOME}/.zprofile
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

run_step "Homebrew packages" \
  brew bundle install --no-upgrade --file=Brewfile --verbose
run_step "Chezmoi initialize" chezmoi init zxkyjimmy --apply --force
run_step "ssh key generate" ../common/ssh.sh
run_step "Setting Desktop keybindings" scripts/keybinds.sh
run_step "Install uv" ../common/uv.sh
run_step "Install rustup" ../common/rustup.sh
run_step "Install mise" ../common/mise.sh
run_step "Install Claude Code" ../common/agent/claude.sh
run_step "Install Codex" ../common/agent/codex.sh
run_step "Install Antigravity" ../common/agent/antigravity.sh
run_step "Setting AI agent attribution" ../common/agent/ai-attribution.sh
run_step "Install skills" ../common/agent/skills.sh
run_step "Install plugins" ../common/agent/plugins.sh

# Generated completions by ${ZDOTDIR:-$HOME}/.completions.zsh
# run_step "Install Zsh Completion" ../common/zsh-completion.sh

# For some reason, the PowerPoint installation tends to crash occasionally
# So I leave it for last.
run_step "Install Microsoft Office" scripts/office.sh

printf '\n🎉 macOS setup completed!\n'
