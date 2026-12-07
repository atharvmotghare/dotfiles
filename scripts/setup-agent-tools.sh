#!/usr/bin/env bash
# Called by bootstrap.sh after the first switch; safe to retry as the login user.
set -euo pipefail

if [ "$(id -u)" = 0 ]; then
  echo 'Run agent setup as the macOS login user, not with sudo.' >&2
  exit 1
fi

export NPM_CONFIG_PREFIX="$HOME/.local"
export NODE_EXTRA_CA_CERTS=/etc/ssl/cert.pem
export PATH="$NPM_CONFIG_PREFIX/bin:$PATH"

# Do not let clone-local npm, skills or Claude settings affect global setup.
cd "$HOME"

node_major=$(node -p 'process.versions.node.split(".")[0]')
if [ "$node_major" != 24 ]; then
  echo 'Agent setup needs Node 24 on PATH. Apply the system config first.' >&2
  exit 1
fi

printf '\n==> Installing user npm globals\n'
npm install --global --ignore-scripts \
  gh-axi chrome-devtools-axi tasks-axi quota-axi lavish-axi backpass acpx skills

printf '\n==> Installing global skills\n'
# Shared ~/.agents/skills for Codex/Pi, plus Claude's own lookup directory.
# Use the skills installer so Topgrade can find and update its global lock.
skills add mattpocock/skills --global --yes --agent claude-code codex pi \
  --skill diagnosing-bugs tdd code-review grill-with-docs handoff
skills add kunchenguid/vision --global --yes --agent claude-code codex pi --skill vision
skills add kunchenguid/kun --global --yes --agent claude-code codex pi --skill kun

printf '\n==> Installing pstack for Claude Code\n'
claude plugin marketplace add cursor/plugins --scope user
claude plugin install pstack@cursor-plugins --scope user
