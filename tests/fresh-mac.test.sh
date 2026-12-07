#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

tmp=${TMPDIR:-/tmp}
scratch=$(mktemp -d "${tmp%/}/dotfiles-fresh-mac.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/bin" "$scratch/home/.agents" "$scratch/config"
export HOME="$scratch/home" XDG_CONFIG_HOME="$scratch/config"
export TRACE="$scratch/trace"

# Assert the evaluated config, not the syntax used to declare these settings.
config=$(nix eval --json "$ROOT#darwinConfigurations.mac.config" --apply '
  c: let h = c.home-manager.users.${c.system.primaryUser}.home; in {
    inherit (c.homebrew.onActivation) cleanup;
    touchId = c.security.pam.services.sudo_local.touchIdAuth;
    brews = map (x: x.name) c.homebrew.brews;
    casks = map (x: x.name) c.homebrew.casks;
    packages = map (x: x.name) h.packages;
    files = builtins.attrNames h.file;
    pstack = h.file.".pi/agent/skills/pstack".source.drvPath;
    inherit (h) sessionVariables sessionPath;
  }
')
jq -e '
  . as $config |
  .cleanup == "zap" and .touchId and
  (["gh", "herdr", "node@24"] - .brews == []) and
  (["wezterm", "claude-code", "zen", "codex", "zed", "whatsapp", "telegram",
    "discord", "kunchenguid/tap/pi-launcher"] - .casks == []) and
  (all(["treehouse-", "no-mistakes-", "topgrade-", "pnpm-"][]; . as $p |
    $config.packages | any(startswith($p)))) and
  ([".config/herdr/config.toml", ".config/topgrade.toml", ".pi/agent/skills/pstack"] - .files == []) and
  ([".config/herdr", ".pi/agent/skills", ".agents/skills"] | all(. as $p | $config.files | index($p) | not)) and
  (.sessionVariables.NODE_EXTRA_CA_CERTS == "/etc/ssl/cert.pem") and
  (.sessionPath | any(endswith("/opt/node@24/bin"))) and
  (.sessionPath | any(endswith("/Library/pnpm/bin")))
' <<<"$config" >/dev/null || fail 'evaluated system configuration is missing expected apps, tools or settings'
pass 'system packages, Touch ID and cleanup policy are declared'

# Setup should use the login user and user-owned npm/skill/plugin locations.
cat > "$scratch/bin/test-tool" <<'MOCK'
#!/bin/bash
set -eu
name=${0##*/}
case "$name:$*" in
  node:*) printf '%s\n' "${DOTFILES_TEST_NODE_MAJOR:-24}" ;;
  npm:--version) printf '11.21.3\n' ;;
  *)
    [[ "$PWD" -ef "$HOME" && "$NPM_CONFIG_PREFIX" == "$HOME/.local" ]]
    [[ "$NODE_EXTRA_CA_CERTS" == /etc/ssl/cert.pem ]]
    printf '%s %s\n' "$name" "$*" >> "$TRACE"
    ;;
esac
MOCK
chmod +x "$scratch/bin/test-tool"
for tool in node npm skills claude; do ln -s test-tool "$scratch/bin/$tool"; done
PATH="$scratch/bin:$PATH" bash "$ROOT/scripts/setup-agent-tools.sh" >/dev/null
trace=$(<"$TRACE")
assert_contains "$trace" 'npm install --global --ignore-scripts gh-axi chrome-devtools-axi tasks-axi quota-axi lavish-axi backpass acpx skills' 'npm global install missing tools'
assert_contains "$trace" 'skills add mattpocock/skills --global --yes --agent claude-code codex pi --skill diagnosing-bugs tdd code-review grill-with-docs handoff' 'Matt Pocock skills not installed globally'
assert_contains "$trace" 'skills add kunchenguid/vision --global --yes --agent claude-code codex pi --skill vision' 'Vision skill missing'
assert_contains "$trace" 'skills add kunchenguid/kun --global --yes --agent claude-code codex pi --skill kun' 'Kun skill missing'
assert_contains "$trace" 'claude plugin marketplace add cursor/plugins --scope user' 'Claude pstack marketplace not registered'
assert_contains "$trace" 'claude plugin install pstack@cursor-plugins --scope user' 'native Claude pstack not installed for the user'
if DOTFILES_TEST_NODE_MAJOR=22 PATH="$scratch/bin:$PATH" bash "$ROOT/scripts/setup-agent-tools.sh" > /dev/null 2>&1; then
  fail 'wrong Node major was accepted'
fi
[[ $(<"$TRACE") == "$trace" ]] || fail 'setup ran installers on the wrong Node major'
pass 'agent setup seeds user globals only with Node 24'

printf '{}\n' > "$HOME/.agents/.skill-lock.json"
for tool in npx pnpm pi git; do ln -s test-tool "$scratch/bin/$tool"; done
topgrade_bin=$(command -v topgrade)
# --only would override config disables. Restrict tool discovery instead so a
# normal dry-run plan includes our PATH fixtures rather than user-installed tools.
plan=$(PATH="$scratch/bin" SHELL=/bin/sh HOMEBREW_NO_AUTO_UPDATE=1 "$topgrade_bin" \
  --config "$ROOT/home/.config/topgrade.toml" --dry-run --no-self-update --no-ask-retry 2>&1) || fail "$plan"
assert_contains "$plan" 'skills update --global' 'native global skills step not selected'
[[ "$plan" == *'/npm update '*--location=global* ]] || fail 'native npm globals step not selected'
assert_contains "$plan" 'NODE_EXTRA_CA_CERTS=/etc/ssl/cert.pem' 'pnpm plan is missing macOS CA bundle'
assert_contains "$plan" '$PNPM_HOME/bin' 'pnpm plan is missing the global bin path'
assert_contains "$plan" 'pnpm update --global' 'pnpm plan is missing the global update'
assert_contains "$plan" 'claude plugin update pstack@cursor-plugins --scope user' 'pstack update is missing'
assert_contains "$plan" 'update --extensions --no-approve' 'global Pi extension update is missing'
assert_not_contains "$plan" 'claude update' 'Claude built-in updater is enabled'
assert_not_contains "$plan" 'git pull' 'Topgrade would pull repositories'
assert_not_contains "$plan" '/pi update' 'Topgrade would self-update standalone Pi'
assert_not_contains "$plan" 'pnpm update -g' 'Topgrade would duplicate the pnpm update without its environment'
pass 'Topgrade plans global skills and targeted plugin updates without Git pulls'

# Build only the skill subtree and reproduce the Home Manager link in the fake home.
pstack_drv=$(jq -er '.pstack' <<<"$config")
pstack=$(nix build --no-link --print-out-paths "$pstack_drv^out")
agent="$HOME/.pi/agent"
mkdir -p "$agent/skills" "$scratch/project" "$HOME/.agents/skills/unslop" "$HOME/.agents/skills/tdd"
ln -s "$pstack" "$agent/skills/pstack"
for name in unslop tdd; do
  printf '%s\n' '---' "name: $name" 'description: Pre-existing shared skill.' '---' > "$HOME/.agents/skills/$name/SKILL.md"
done

pi_bin='/Applications/Pi Launcher.app/Contents/Resources/pi/pi'
if [[ ! -x "$pi_bin" ]]; then pi_bin=$(command -v pi || true); fi
if [[ -z "$pi_bin" ]]; then
  printf 'skip: Pi Launcher and standalone Pi not found for skill discovery and invocation\n'
  exit 0
fi
pi_fixture() (
  cd "$scratch/project"
  "$pi_bin" --agent-dir "$agent" --offline --no-approve --no-context-files --no-extensions --no-tools --no-session \
    --extension "$ROOT/tests/fixtures/pi-pstack-provider.ts" --model pstack-smoke/offline "$@"
)
commands=$(pi_fixture --mode rpc <<< '{"type":"get_commands"}')
jq -es --arg agent "$agent" --arg shared "$HOME/.agents/skills" '
  [ .[] | select(.command == "get_commands" and .success) | .data.commands[] | select(.source == "skill")
    | [.name, .sourceInfo.path, .sourceInfo.scope] ] | sort == ([
      (["pstack-in-your-own-words", "pstack-sharpen", "pstack-unslop", "pstack-why"][] as $name
        | ["skill:" + $name, $agent + "/skills/pstack/" + $name + "/SKILL.md", "user"]),
      (["tdd", "unslop"][] as $name | ["skill:" + $name, $shared + "/" + $name + "/SKILL.md", "user"])
    ] | sort)
' <<<"$commands" >/dev/null || fail 'Pi did not discover exactly the namespaced pstack and existing shared skills'
pass 'Pi discovers only the audited pstack skills and keeps existing global skills'

# Check both native skill expansion and completion of a turn without using a live model.
argument='Make a report about slow CSV imports.'
pi_fixture --mode json --print "/skill:pstack-sharpen $argument" > "$scratch/sharpen.jsonl"
jq -es --arg argument "$argument" '
  [ .[] | select(.type == "message_end") | .message ] as $messages |
  any($messages[]; .role == "user" and any(.content[];
    .text | startswith("<skill name=\"pstack-sharpen\"") and
    contains("I want a deeper version of this task, not a bigger one.") and endswith($argument))) and
  any($messages[]; .role == "assistant" and .provider == "pstack-smoke" and .stopReason == "stop")
' "$scratch/sharpen.jsonl" >/dev/null || fail 'Pi did not expand or complete the pstack sharpen turn'
pass 'Pi expands /skill:pstack-sharpen and completes an offline turn'
