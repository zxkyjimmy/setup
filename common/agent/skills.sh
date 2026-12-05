#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"

# Load mise-managed tools into the current shell.
eval "$(mise env -s bash)"

# General software engineering
npx --yes skills@latest add mattpocock/skills \
  --global \
  --agent claude-code codex antigravity-cli \
  --skill '*' \
  --yes

# Herdr
npx --yes skills@latest add herdrdev/herdr \
  --global \
  --agent claude-code codex antigravity-cli \
  --skill herdr \
  --yes

# Autonomous research and optimization
npx --yes skills@latest add uditgoenka/autoresearch \
  --global \
  --agent claude-code codex \
  --skill autoresearch \
  --yes

# Scientific research and machine learning
scientific_skills=(
  # Research methodology
  literature-review
  scientific-brainstorming
  scientific-critical-thinking
  hypothesis-generation
  experimental-design
  statistical-analysis
  exploratory-data-analysis
  scientific-visualization
  scientific-writing

  # Reinforcement learning and machine learning
  stable-baselines3
  pufferlib
  torch-geometric
  pytorch-lightning
  scikit-learn
  optimize-for-gpu
)

npx --yes skills@latest add K-Dense-AI/scientific-agent-skills \
  --global \
  --agent claude-code codex antigravity-cli \
  --skill "${scientific_skills[@]}" \
  --yes

# Experiment tracking
npx --yes skills@latest add wandb/skills \
  --global \
  --agent claude-code codex antigravity-cli \
  --skill wandb-primary \
  --skill wandb-autoresearch \
  --skill wandb-eval-tables \
  --yes

# Skill discovery
npx --yes skills@latest add vercel-labs/skills \
  --global \
  --agent claude-code codex antigravity-cli \
  --skill find-skills \
  --yes
