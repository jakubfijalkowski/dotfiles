# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Personal **Arch Linux** dotfiles for a Hyprland/Wayland desktop. There is no
build, no test suite, and no application to run — the "code" here is
configuration. Notable stacks: Hyprland (compositor), a QuickShell status bar,
Neovim, and zsh (zsh4humans + powerlevel10k).

## Sub-project CLAUDE.md files — read the local one first

Four areas carry their own `CLAUDE.md` with rules that **override** this file
for work inside them. When a task touches one of these, read (load) that file
before editing — it is the source of truth for that stack:

- `config/quickshell/CLAUDE.md` — the QuickShell bar (QML): theming, drawers,
  notifications, hot-reload, and the do → screenshot → undo testing loop.
- `config/hypr/CLAUDE.md` — the Hyprland config (Lua via the `hl` table, **not**
  hyprlang). Insists on reading the live API stubs/wiki before every edit.
- `config/nvim/CLAUDE.md` — the Neovim config (lazy.nvim, native LSP): targets
  latest Neovim, prefers native APIs and cutting-edge plugins.
- `pkgs/CLAUDE.md` — our own and forked AUR packages, built by `pkgs` in a
  clean chroot into the local `[dotfiles]` repo; `/pkgs-fork` forks and
  changes a package, `/pkgs-sync` keeps forks in step with the AUR.

## Deployment model — the repo *is* the live config

Files are **symlinked into this repo** rather than copied out. A symlink may be
a whole directory (`~/.config/quickshell` → `config/quickshell`,
`~/.config/hypr/conf` → `config/hypr/conf`) or a single file (`~/.zshrc` →
`zshrc`, `~/.local/bin/check-updates` → `scripts/check-updates`). Consequences:

- Editing a repo file edits the running config directly — no install/sync step.
- `./bootstrap` (repo root) sets up a fresh Arch install: it installs
  `packages/` (as root, then yay for the AUR), builds `pkgs/`, makes the
  links, and copies `etc/` and enables services as root. It is safe to
  re-run: it skips what is already in place, backs up what it replaces into
  `~/.dotfiles.bak` (`/root/.dotfiles.bak` for system files), and leaves an
  active firewall alone. Machine-specific parts (AMD or Intel drivers, keeping
  a laptop's NVIDIA card off, the Limine hook, Wi-Fi via iwd, the laptop
  backlight rule, VS Code) apply only where present. **This PC's live config is
  the reference**: when the two disagree, change `bootstrap`, not the machine.
- Don't assume every repo file is live on a given machine. Verify with
  `ls -l` on the target before relying on a change being live.
- Most stacks pick up changes on save (Hyprland reloads, QuickShell hot-reloads,
  zsh on new shell). See the sub-project file for the reload rule.

## Directory map

| Path | Symlinks to | Notes |
|---|---|---|
| `config/` | `~/.config/` | quickshell, hypr, nvim (each with its own CLAUDE.md), plus bat, ghostty, walker, wpaperd, satty, fontconfig, systemd, uwsm, wireplumber, Code |
| `zsh/`, `zshrc` | `~/.zsh/`, `~/.zshrc` | `zshrc` sources the `zsh/*.zsh` modules; `~/.local/zshrc` holds per-machine overrides (untracked) |
| `scripts/` | `~/.local/bin/` | `check-updates`, `claude-usage`, `codex-usage`, `pkgs`, `yubikey-touch-requester`, `unblock-docker-bridge` — referenced by the bar and keybinds; `setup-keyring-unlock` is a one-off, run from the repo after `bootstrap` and not linked: it makes the machine's `piv-unlock` vault, which stays out of git |
| `pkgs/` | — | our own and forked AUR packages (PKGBUILDs), built into the `[dotfiles]` repo at `/srv/pkgs`; see `pkgs/CLAUDE.md` |
| `etc/` | `/etc/` | system files (pacman, aurutils, systemd-networkd, sddm, pam, udev, modprobe, iwd, tlp) — copies, not links: editing these needs **root**, and they are not hot-reloaded |
| `packages/` | — | what `bootstrap` installs, one name per line, sorted: `base` (official repos), `aur` (chaotic-aur and the AUR), `amd` and `intel` (by CPU), `laptop` (with a battery). Those for this PC (`base`, `aur`, `amd`) are kept in sync with what's installed, except what is left out on purpose: Docker (and `ufw-docker`, which pulls it in), Tailscale, games (Steam, Heroic, gamescope), virtual machines (QEMU, libvirt, virt-manager, dnsmasq), and what is unused or a duplicate (`ttf-iosevka`, `ttf-iosevka-nerd`, `rclone`, `azure-kubelogin`, `kooha`, `gnome-tweaks`, `openvpn`, `vdpauinfo`). `lib32-vulkan-*` stays: without it, installing Steam later picks NVIDIA's driver. One missing name fails the whole install |
| `usb/` | — | the install stick. `build` adds `install` to the official Arch ISO (no root needed); `install` sets up a plain Arch, encrypted with YubiKeys if asked, clones this repo from GitHub and has `bootstrap` start on the first boot |
| `gitconfig`, `gnupg/`, `fdignore` | `~/.gitconfig`, `~/.gnupg/`, … | misc dotfiles |
| `~/.dotfiles-private` | — | a separate **private** repo, as this one is public: git identities, SSH keys, `pam_u2f`. It has its own `bootstrap`, run by hand after this one: on a fresh install the private repo is not there yet, so `./bootstrap` here must not depend on it |

## Conventions

- **Commits are short, imperative, and scope-prefixed**: `scope: summary`, where
  the scope is the area touched — `quickshell:`, `hypr:`, `nvim:`, `zsh:`,
  `packages:`, `pkgs:`, `etc:`, `scripts:`. Keep the summary to one terse line.
- **Commits are GPG-signed** (`commit.gpgsign = true`) — a commit may block on a
  pinentry passphrase prompt that only the user can answer. Commit/push only when
  asked.
- **Formatting** repo-wide is set by `.editorconfig`: UTF-8, LF, 2-space indent,
  final newline, trimmed trailing whitespace. Lua (nvim + hypr) is additionally
  formatted with **stylua** — it is not on `PATH`; use the mason binary at
  `~/.local/share/nvim/mason/bin/stylua`. Syntax-check Lua with `luac -p <file>`.
