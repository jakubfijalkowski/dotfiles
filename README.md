.dotfiles
=========

Nothing fancy, just a couple of .files that I use on **Arch Linux** with a
Hyprland/Wayland desktop. All configured so that I can abuse my
[ErgoDox EZ](https://configure.ergodox-ez.com/ergodox-ez/layouts/B47Rx/latest/0)
keyboard.

Notable software used by this config:

 1. [Hyprland](config/hypr/hyprland.lua) - the compositor, configured in Lua
    (not hyprlang) via [`conf/`](config/hypr/conf), plus hyprlock/hypridle.
 2. [QuickShell](config/quickshell) - the status bar, drawers and notification
    toasts (QML).
 3. [zsh](zshrc) - [zsh4humans](https://github.com/romkatv/zsh4humans/blob/master/.zshrc)
    + [powerlevel10k](https://github.com/romkatv/powerlevel10k), with the
    modules in [`zsh/`](zsh).
 4. [Neovim](config/nvim/init.lua) - lazy.nvim and the native LSP client.
 5. [Ghostty](config/ghostty/config) as the terminal.
 6. [walker](config/walker/config.toml) as the launcher.

## Layout

| Path | Goes to | What |
|---|---|---|
| [`config/`](config) | `~/.config/` | hypr, quickshell, nvim, ghostty, walker, wpaperd, satty, bat, fontconfig, uwsm, Code |
| [`zsh/`](zsh), [`zshrc`](zshrc) | `~/.zsh/`, `~/.zshrc` | shell config; `~/.local/zshrc` holds per-machine overrides (untracked) |
| [`scripts/`](scripts) | `~/.local/bin/` | helpers referenced by the bar and keybinds |
| [`etc/`](etc) | `/etc/` | system files (pacman, aurutils, systemd-networkd, sddm, pam, udev, iwd) |
| [`pkgs/`](pkgs) | `/srv/pkgs` | own and forked AUR packages, built by `pkgs` into a local `[dotfiles]` repo |
| [`usb/`](usb) | - | the install stick: `build` makes its image, `install` runs on it |
| [`packages/`](packages) | - | what `bootstrap` installs: `base` (official repos), `aur` (chaotic-aur and the AUR), `amd`, `intel` and `laptop` (only on such machines) |

The user config is **symlinked** into this repo, so editing a file here edits
the running config directly - most stacks pick the change up on save. The
`etc/` files are copies and have to be put in place again after a change.

## Setup

### From a USB stick

`usb/build` makes the image out of the official Arch ISO (it needs
`libisoburn` and `mtools`, but no root). Write it to a stick, boot it in UEFI
mode with Secure Boot off, and answer its questions: Ethernet or Wi-Fi, the
host name, the user, whether to encrypt, and the disk, **which it erases
whole**. It installs a plain Arch with Limine, clones this repo from GitHub
(so push first) and reboots. `./bootstrap` then starts by itself.

```sh
usb/build ~/Downloads/dotfiles-arch.iso
sudo dd if=~/Downloads/dotfiles-arch.iso of=/dev/sdX bs=4M oflag=sync status=progress
```

With encryption (LUKS2, everything but `/boot`), each boot needs one of the
enrolled YubiKeys, its FIDO2 PIN and a touch. The installer enrolls as many
keys as you like, one at a time, and tells the slot each one gets: note it
down, as nothing else tells them apart. It also makes a recovery key, shown at
the end and kept in `/root/luks-recovery-key.txt`: print it, then delete the
file. To boot with it, leave the YubiKey out and wait 30 seconds.

```sh
sudo systemd-cryptenroll --fido2-device=auto         # add a key: plug in only that one
sudo systemd-cryptenroll                             # list the slots
sudo systemd-cryptenroll --wipe-slot=3 /dev/nvme0n1p2  # forget a lost key
```

Adding a key asks for the "current passphrase": that is the recovery key.

### On an Arch that is already there

`./bootstrap` turns a plain Arch install into this setup. The install needs:

 - `base linux linux-firmware sudo git`, a working network, the time zone and
   the hostname. On Wi-Fi the network has to be `iwd` with systemd-networkd;
 - your user, in `wheel`, with `wheel` allowed in sudoers;
 - a boot loader. With Limine in `/boot/EFI/limine`, a pacman hook keeps it up
   to date.

Then, as your user:

```sh
git clone https://github.com/jakubfijalkowski/dotfiles.git ~/.dotfiles
~/.dotfiles/bootstrap
```

It asks for the sudo password, then runs on its own (AUR packages are built
without showing their PKGBUILDs). It installs the packages, links the config,
copies `etc/`, sets up the firewall and enables the services. If it stops,
run it again: it only does what is still missing. Reboot at the end.

It picks the drivers by itself: AMD or Intel, plus Wi-Fi and brightness keys on
a laptop. In a laptop with both Intel and NVIDIA graphics, the NVIDIA card stays
off and everything runs on the Intel one. A display output wired to the NVIDIA
card, often HDMI, doesn't work until its driver is installed.

It leaves the accounts and private files to you:

 - `gh auth login`, then clone the private `dotfiles-private` repo to
   `~/.dotfiles-private` and run its own `bootstrap`. It has the git
   identities, the SSH keys and the YubiKeys for sudo, SDDM and hyprlock (until
   then they ask for the password);
 - `~/.dotfiles/scripts/setup-keyring-unlock`, once, from the desktop, so that a
   YubiKey unlocks the keyring at login. It asks for the keyring's current
   password and changes it to a random one. It takes any number of YubiKeys, and
   running it again adds more. Each machine has its own vault, in
   `~/.local/share/piv-unlock`;
 - the GPG secret key;
 - `~/.local/share/wallpapers`, with `hyprlock.png` for the lock screen;
 - 1Password, Claude and the rest.

Docker (with `ufw-docker`), Tailscale, games (Steam, Heroic, gamescope) and
virtual machines (QEMU, libvirt, virt-manager, dnsmasq) are not part of it:
install and enable them by hand where they are needed.
