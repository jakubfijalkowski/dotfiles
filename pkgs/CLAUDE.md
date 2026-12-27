# Custom packages

Our own pacman packages and our forks of AUR packages, one package base per
folder (a PKGBUILD and whatever it ships). `pkgs` (`scripts/pkgs`, on PATH)
builds them in a clean chroot (aurutils' `aur build --chroot`) into the local
repo `[dotfiles]` at `/srv/pkgs`. That repo is listed **first** in
`etc/pacman.conf`, so:
- yay and pacman install and upgrade these like any repo package;
- a fork wins over the same name anywhere else: the AUR, chaotic-aur, even
  core and extra. pacman takes the first repo that has a name, whatever the
  version.

## Two kinds

- **Forks** carry a `.vendor` file:
  - `commit=` is the AUR commit the copy is based on;
  - `version=` is that commit's version.

  `/pkgs-fork` (`.claude/skills/pkgs-fork`) creates and changes a fork.
  `pkgs check` compares forks with the AUR, and the bar's Packages pill lists
  the ones the AUR has moved past (or removed). Clicking one opens Claude on
  `/pkgs-sync` (`.claude/skills/pkgs-sync`), which rebases the fork or drops
  it.
- **Own** packages have no `.vendor` and nothing upstream to track.

## Rules

- **A fork's pkgrel carries a suffix.** AUR `pkgrel=3` becomes `3.1` here.
  Bump it again (`3.2`) with every later change, because pacman only moves
  to a higher version. `pkgs build` refuses a fork without the suffix. Own
  packages bump pkgrel as usual.
- **Vendor before changing.** `pkgs vendor <pkgbase>` copies the AUR files
  unchanged, minus the AUR's `.gitignore`, which would hide our new files.
  Commit that copy as-is (`pkgs: vendor <pkgbase> <version>`), then the
  change, so `git log -p` shows our part on its own.
- **Fixes to the program are patch files.** List them in `source=`, apply them
  in `prepare()`, and update the checksums
  (`SRCDEST=~/.cache/pkgs/src updpkgsums`; without `SRCDEST` the downloads
  land here).
- **Mark our changes.** Put a `# dotfiles: <why>` comment next to each change
  in the PKGBUILD, and a line saying what and why at the top of each patch.
  `/pkgs-sync` reads these to tell whether the AUR has caught up.
- **Test with `pkgs build`, never `makepkg -si`.** Never install anything
  from here by hand.
- **Only the user runs `pkgs build`. Claude never does.** It needs root for
  the chroot (sudo via pam_u2f, a YubiKey touch, usually two), and Claude's
  shell has no terminal for sudo. Claude prepares the package (PKGBUILD,
  checksums, `.SRCINFO`), then asks the user to run `pkgs build <pkgbase>`
  and waits for the result. To diagnose a failure, Claude reads the logs.
- **Keep `.SRCINFO` current.** Regenerate it with
  `makepkg --printsrcinfo > .SRCINFO` after each PKGBUILD change. `pkgs build`
  also rewrites it, and `pkgs check` reads it.
- **Nothing built goes into git.** Packages land in `/srv/pkgs`, downloads in
  `~/.cache/pkgs/src` and logs in `~/.cache/pkgs/log`.
- **chaotic-aur also suffixes pkgrel** on its rebuilds, so a fork can tie with
  the installed chaotic build. `pkgs check` tells the two apart by build date
  and reports `stock`; `pkgs install <pkg>` puts ours in place.
- Commit scope: `pkgs:`.

## Commands

| | |
|---|---|
| `pkgs check [--json]` | Status of every package. A fork compares its `.vendor` commit with the AUR's HEAD. Statuses: `behind`, `gone`, `unbuilt` (source version ≠ repo version), `stock` (someone else's build is installed and an upgrade won't replace it), `ok`, `unknown` (AUR unreachable). |
| `pkgs vendor <pkgbase>` | Copy an AUR package into `pkgs/` as a fork. |
| `pkgs build [-f] [pkg…]` | Build into `[dotfiles]`; without names, every `unbuilt` package. `-f` rebuilds an existing version. Installing stays a normal `yay -Syu`. |
| `pkgs install <pkg>` | `pacman -S dotfiles/<names>`: switch to our build. |
| `pkgs drop <pkg>` | Remove a package from `pkgs/` and from the repo. The installed build stays until you replace it (`yay -S`). |

## Setup

`./bootstrap` creates `/srv/pkgs` with an empty repo, copies
`etc/pacman.conf` and `etc/aurutils/pacman-x86_64.conf`, and links `pkgs`. It
also runs `pkgs build` when something here is unbuilt, and installs our own
packages (not the forks, which stand in for something in `packages/`).
- The repo sits outside `$HOME` because pacman downloads as the `alpm` user,
  which can't enter `$HOME`.
- The chroot's pacman config lists the official repos plus `[dotfiles]`, with
  no chaotic-aur.
- aurutils and devtools come from `packages/`.
- The first `pkgs build` creates the chroot in `/var/lib/aurbuild/x86_64`.
