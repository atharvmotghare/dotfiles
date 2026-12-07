# dotfiles

<p align="center">
  <a href="https://discord.gg/Wsy2NpnZDu"
    ><img
      alt="Discord"
      src="https://img.shields.io/discord/1439901831038763092?style=flat-square&label=discord"
  /></a>
</p>

Watch the walkthrough: https://youtu.be/5N-okeDdIuI

Atharv's personal Mac setup, based on Kun's dotfiles and managed with nix-darwin and Home Manager.
One bootstrap command installs the setup on a fresh Apple Silicon Mac; account sign-ins are interactive.

## Contributing / Using This Repo

These are my personal dotfiles, shared publicly so people can read them, learn from them, and fork them freely.
Feature requests aren't accepted. The workflow closes pull requests from anyone other than the repository owner.
If you find a bug, please open a GitHub Issue using the bug report template.

## What you get

Running the switch builds:

- System settings: Touch ID for `sudo`, dark mode, key repeat, dock, Finder and trackpad
- Homebrew: WezTerm, Claude Code, Zen, Codex, Zed, WhatsApp, Telegram, Discord, Pi Launcher, Herdr, `gh` and Node 24/npm
- Nix user packages: ripgrep, fd, fzf, jq, lazygit, Neovim, Hack Nerd Font, pnpm, Topgrade, Treehouse and no-mistakes
- User npm tools: gh-axi, chrome-devtools-axi, tasks-axi, quota-axi, lavish-axi, Backpass and acpx
- Global agent skills: diagnosing-bugs, tdd, code-review, grill-with-docs, handoff, Vision and Kun
- pstack: the native plugin in Claude Code and a [pinned skill subset in Pi](#pstack-in-pi)
- Shell (zsh, aliases, starship prompt)
- Editor (Neovim config with the rose-pine moon theme)
- Terminal (WezTerm config with the rose-pine moon theme and dimmed unfocused windows)
- Agent configs (Claude, Codex, opencode all share one AGENTS.md)
- Pi theme, local extensions, UI and model settings, plus two deliberately pinned third-party Pi packages

## Prerequisites

- Apple Silicon Mac, administrator access and a network connection.
- If `git` prompts for Apple's Command Line Tools, install them with `xcode-select --install`, then retry the clone.
- Intel is not the target of this setup. Its `hostPlatform` would need to change in `configuration.nix`, and the locked Nix inputs and app availability would need to be checked separately.

## Fresh-machine setup

On a brand new Mac, from a bare clone of this repo:

```sh
git clone https://github.com/atharvmotghare/dotfiles.git
cd dotfiles
```

Before you run it: review "Make it yours" below.
Change the host label or CPU architecture if needed, and read the Homebrew cleanup warning.
`bootstrap.sh` applies the config to your machine, so do this first.

```sh
./bootstrap.sh
```

`bootstrap.sh` does five things, in order:

1. Installs Determinate Nix, if it isn't already installed.
2. Symlinks this repo to `~/.dotfiles`.
   This has to happen before the first build, because `home.nix` points at config files through `~/.dotfiles`.
3. Checks the `user` configured in `flake.nix` against your actual macOS username, and offers to fix it for you if they differ.
4. Runs the first `darwin-rebuild switch`.
   It fetches the `darwin-rebuild` tool from the nix-darwin 26.05 release branch, then applies this repo's locked flake config, including the Pi pstack skills.
5. As the login user (not root), installs the npm tools and global skills, and installs the native Claude Code pstack plugin from Cursor's public marketplace.

Open a new login shell afterward so the managed paths take effect. If only the last step fails, retry it from that shell with `bash scripts/setup-agent-tools.sh`; there's no need to switch again. npm globals live under `~/.local`, and the skills installer maintains its own lock and agent links under your home directory.

**Finish interactively:**

- Enroll a fingerprint in macOS System Settings before using Touch ID with `sudo`.
- Run `gh auth login` for GitHub (`gh-axi` uses `gh`'s session). Sign in to Claude Code, Codex, Pi Launcher and the desktop apps you use. Pi model settings do not supply any credentials; use Pi's sign-in or your provider's credential setup.
- For local `chrome-devtools-axi` browsing, provide a compatible Chrome binary (Chrome or Chrome for Testing), or configure a DevTools endpoint yourself. Zen is the daily browser, not a substitute for Chrome in this tool. Backpass/acpx use the authenticated agent of your choice; quota-axi reads supported providers' local sessions.
- The global skills installed in step 5 are shared with Codex/Pi and linked for Claude Code. Claude-specific frontmatter such as `context: fork` and hooks don't automatically work in other agents. Pi's separate pstack subset is not installed into Codex. For Herdr's optional agent-state hooks, use its [agent integration setup](https://herdr.dev/agent-guide.md); this repo doesn't carry generated hooks.
- Treehouse and no-mistakes are installed as checksummed Nix packages. Bootstrap doesn't allocate worktrees, configure validation runners or start a no-mistakes daemon. Set up the latter only where wanted using the [no-mistakes docs](https://kunchenguid.github.io/no-mistakes/start-here/installation/). After a Nix no-mistakes upgrade, restart its daemon separately when idle.

On an existing Mac, back up and reconcile a pre-existing `~/.dotfiles` directory and any Home Manager link conflicts (notably `~/.config/topgrade.toml` and `~/.claude/settings.json`) before switching. If upgrading from the old `~/.config/herdr` directory symlink, back up its contents, unlink the old symlink and restore runtime files locally into the real directory, leaving `config.toml` for Home Manager. Don't copy credentials, package caches, plugin state or session files into this repo.

### Validate without applying

Once Nix is installed (`bootstrap.sh` step 1 handles that), you can check that the config builds without touching your system - handy when you have edited something:

```sh
nix flake check --no-build
nix build .#darwinConfigurations.mac.system --dry-run
```

If you renamed the host label in "Make it yours", substitute your label for `mac` in these commands. Run `bash tests/pi-calm.test.sh` and `bash tests/fresh-mac.test.sh` (requires Nix, `jq` and Topgrade) for the repository's regression checks. The fresh-Mac check builds the pinned pstack subtree and uses the Pi Launcher engine, or standalone Pi, to exercise a skill in a temporary home with an offline test provider. These checks don't activate macOS settings or sign into any accounts.

## Daily use

Edit the config files in place, then apply:

```sh
./rebuild.sh
```

No separate build-and-copy step.

Use `topgrade --dry-run` to preview updates, then `topgrade` to apply them. The managed config leaves native steps such as Homebrew, npm, Nix and installed global skills enabled. It updates Claude Code's native pstack plugin (not Claude's built-ins) and Pi's global extensions without approving project-local files. Pi's pstack skills change only when you [refresh their pins and rebuild](#pstack-in-pi). The pnpm step supplies the macOS CA bundle and adds both `~/Library/pnpm` and its `bin` directory to `PATH`; TLS verification remains enabled. Git repository pulls are manual, including pulls of these dotfiles. Topgrade doesn't advance this repo's flake lock or replace its pinned Treehouse/no-mistakes releases.

## Make it yours

This repo is mine.
If you clone it, review these before you run `bootstrap.sh`:

- **Username**: run `./bootstrap.sh` (it detects your macOS username and offers to set it) OR change the single `user = "atharvmotghare"` line in `flake.nix`.
  Everything else (`configuration.nix`, `home.nix`, home directory paths) is threaded from that one variable.
- **Host label** `"mac"`, in three places: `flake.nix` (the `darwinConfigurations."mac"` name), `rebuild.sh:5` (the `#mac` at the end of the flake reference), and `bootstrap.sh`'s first-switch command (also `#mac`).
  All three have to match.
- **CPU architecture**, `hostPlatform` in `configuration.nix` (see Prerequisites above).

**Git identity:** this config deliberately does not set your git name or email.
Git will stop your first commit and tell you to set them (`git config --global user.name "Your Name"` and `git config --global user.email you@example.com`).
If you'd rather manage that declaratively, add this back to `home.nix` with your own identity:

```nix
programs.git = {
  enable = true;
  settings.user = {
    name = "Your Name";
    email = "you@example.com";
  };
};
```

**Homebrew cleanup warning:** `configuration.nix` sets `homebrew.onActivation.cleanup = "zap"`.
That means every time you switch, Homebrew removes any package or cask on your machine that isn't listed in the `brews` and `casks` arrays in `configuration.nix`.
If you already have Homebrew stuff installed that isn't in that list, the first switch will uninstall it.
Read through `brews` and `casks` before you run `bootstrap.sh` or `rebuild.sh` for the first time, and add anything you want to keep.

**About `herdr`:** it's in the `brews` list.
It's a real public Homebrew formula (`brew info herdr` finds it in homebrew-core, no tap needed), so it will install fine.
If you don't use it, just remove it from `brews` in your copy.

**Heads-up:**

- `home/AGENTS.md` is my personal agent policy, and `home.nix` installs it for Claude, Codex, and opencode.
  If you clone this repo, you'd silently inherit my agent instructions - edit or delete `home/AGENTS.md` if you don't want that.
- The `cc` and `co` shell aliases in `home.nix` are high-agency shortcuts: `claude --dangerously-skip-permissions` and `codex --full-auto`.
  They're convenient for me, but know what they do before you use them.

## Repo tour

- `flake.nix` - the entry point.
  Wires up nixpkgs, nix-darwin, home-manager, and nix-homebrew, and declares the `mac` machine.
- `configuration.nix` - system-level config: macOS defaults, Homebrew.
- `home.nix` - user-level config: shell, packages, prompt, and the symlinks described below.
- `packages/agent-tools.nix` - checksummed Nix packages for the Treehouse and no-mistakes releases.
- `packages/pi-pstack.nix` - checksummed, namespaced pstack skills for Pi.
- `scripts/setup-agent-tools.sh` - unprivileged npm, skills and Claude plugin setup called by `bootstrap.sh`.
- `rebuild.sh` - re-applies the config after the first switch.
  Run this every time you make a change.
- `home/` - the actual config files that get symlinked into place; the sections below explain the shared symlink model and Pi's narrower selective setup.

## How the symlinks work

The files under `home/` are the real files - editing them here is editing your live config, no rebuild needed to see the change in your editor.
`home.nix` uses `mkOutOfStoreSymlink` to point paths like `~/.config/nvim` straight at `home/.config/nvim` in this repo, so the two never drift out of sync.
You only run `./rebuild.sh` when you change something that isn't just a symlinked file, like a package list or a system default.

## Pi configuration

Homebrew installs [Pi Launcher](https://github.com/kunchenguid/homebrew-tap). The standalone `pi` CLI is optional; follow the [official Pi instructions](https://pi.dev) if you prefer to use it, for example:

```sh
npm install -g --ignore-scripts @earendil-works/pi-coding-agent
```

Home Manager owns exactly two repository-authored Pi directories: `~/.pi/agent/themes` and `~/.pi/agent/extensions`. It also links `models.json` and `settings.json` as individual files. The local extension directory is for public, repository-authored extensions only - third-party package code never belongs there. Run `/reload` after editing a local extension or other Pi resources. The terminal-title extension shows a spinner while Pi is working, then a completion mark with the session name or current directory. The `rose-pine-moon` theme was authored clean-room from the public [Rosé Pine Moon palette](https://rosepinetheme.com/palette) and Pi's [public theme schema](https://raw.githubusercontent.com/earendil-works/pi/main/packages/coding-agent/src/modes/interactive/theme/theme-schema.json), not from a private or live theme file.

### pstack in Pi

Pi Launcher discovers these [upstream pstack](https://github.com/cursor/plugins/tree/main/pstack) Agent Skills after the first switch. Pick a command from Pi's `/skill:` menu or enter it directly:

| Command | Use it to |
| --- | --- |
| `/skill:pstack-in-your-own-words` | Restate your goal before work starts. |
| `/skill:pstack-sharpen Make a report about slow CSV imports.` | Get a better prompt without doing the task. |
| `/skill:pstack-unslop` | Revise prose without changing its meaning. |
| `/skill:pstack-why` | Explain a decision from Git history and, if needed, forge discussions. Access to those discussions depends on your GitHub login. |

Home Manager links only `~/.pi/agent/skills/pstack/`. It changes each upstream skill's frontmatter name to `pstack-*` to avoid collisions; the workflow text stays upstream. The shared `~/.agents/skills` directory and Pi's other skills are untouched. No setup command, new extension, or model routing config is needed.

This is a subset, not a port of the plugin. Upstream ships a [Claude Code adapter](https://github.com/cursor/plugins/tree/main/harness/pstack) but no Pi adapter. Pi's native skills do not provide pstack's `Task` subagents or per-role model routing. The full `poteto-mode` also calls `/deslop`, `control-cli`, and `control-ui` from Cursor Team Kit. Those playbooks, `setup-pstack`, and pstack's duplicate `tdd` are not installed in Pi. Use the native plugin in Claude Code (`/pstack:poteto-mode`, `/pstack:setup-pstack`); Cursor-specific features such as Bugbot, cloud agents, and Benny automations still require Cursor where supported.

To refresh the Pi subset, review the selected `SKILL.md` files and any new dependencies at a new `cursor/plugins` commit. Update `rev` and the matching hashes in `packages/pi-pstack.nix` (run `nix store prefetch-file --json <raw-file-URL>` for each selected file and `LICENSE`). Run `bash tests/fresh-mac.test.sh`, then `./rebuild.sh` and `/reload` in Pi. Topgrade does not advance these reviewed pins.

### Pi Calm

`home/.pi/agent/extensions/calm` is a standalone local Pi extension. Home Manager's existing global extensions-directory link makes Pi auto-load it without another declaration. `/calm` toggles a conversation-only presentation mode and is off by default. Its choice is stored locally in `~/.pi/agent/calm` (or the directory selected by `PI_CODING_AGENT_DIR`), not in this repository or Home Manager. Adapted from Firstmate under the bundled MIT license, Calm imports no Firstmate modules and has no Firstmate runtime dependency.

When enabled, Calm hides collapsed thinking and the call/result shells for Pi's seven built-in tools (`read`, `bash`, `edit`, `write`, `grep`, `find`, and `ls`) without leaving blank transcript rows. During an active run it replaces Pi's working row with a two-line animated blue-water, yellow-boat widget. `/calm` restores Pi's stock rendering and preserves the existing Ctrl+O tool-expansion choice.

Calm never changes prompts, tool execution, model context, session data, or ordering. `/share` and `/export` use the complete stock transcript. Generic custom tools, images, and unsupported Pi transcript classes deliberately remain visible because Pi has no safe general-purpose transcript filter. If a future Pi release no longer exports the exact collapsed-thinking rendering seam, Calm logs one diagnostic and leaves only that adapter disabled; all other behavior remains available.

Pi's package system declares two third-party sources in the linked global `settings.json`:

- `npm:pi-web-access@0.14.0` - the exact public npm release for web access.
- `npm:@ryan_nookpi/pi-extension-codex-fast-mode@0.2.6` - the exact public npm release from `ryan_nookpi`.

The versions are immutable pins, so Pi does not move them during package updates. Deliberate updates require a new source and security audit, followed by an explicit pin change in `home/.pi/agent/settings.json`. On Pi 0.82.0, global settings declarations install missing pinned packages automatically at startup. No one-time install command is required. Pi keeps the downloaded npm package trees in its own unmanaged `~/.pi/agent/npm` runtime directory, outside Home Manager and Git tracking.

Both packages execute with your full user permissions and must be trusted like any other executable code.

Home Manager deliberately does not manage `~/.pi/agent` itself, or Pi authentication, sessions, trust decisions, caches, npm/git package trees, or any other runtime state. The model overrides contain no credentials or endpoint settings, do not choose a default model, and only take effect after you authenticate Pi yourself. Neither the launcher nor any downloaded Pi package source code is vendored in this repository.

## Notes

The first time you launch `nvim`, it bootstraps [lazy.nvim](https://github.com/folke/lazy.nvim) by cloning plugins from GitHub.
That needs network access once; after that it's offline.
Neovim and WezTerm both use the rose-pine moon theme.
Neovim keeps italics off and uses a transparent background on macOS, Windows, and WSL so it matches the terminal setup.

## License

This repo is licensed under MIT No Attribution.
See `LICENSE`.
