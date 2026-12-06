---
name: pkgs-fork
description: Fork an AUR package into ~/.dotfiles/pkgs and make our change to it, whether a PKGBUILD fix or a patch to the program itself, then have the user build it in the clean chroot, and commit. Use when asked to fix, patch, fork or vendor an AUR package, or to change a package that is already in pkgs/.
argument-hint: "<pkgbase> <what to change>"
allowed-tools: Bash(pkgs check) Bash(pkgs check *) Bash(git ls-remote *) Bash(git clone *)
---

# Fork an AUR package and change it

Read `pkgs/CLAUDE.md` first: it covers the layout, `.vendor`, the pkgrel
suffix and the `# dotfiles:` marker.

`$ARGUMENTS` holds the package, then what to change. If the change is missing
or could mean several things, ask before starting. The AUR keys its git repos
by pkgbase. If you were given a pkgname, look up its base:
`curl -s 'https://aur.archlinux.org/rpc/v5/info?arg[]=<name>' | jq -r '.results[0].PackageBase'`.

Work in the session scratchpad. Never extract sources or build inside the
dotfiles, and never install anything yourself.

## 1. Get the fork

- **`pkgs/<pkgbase>/` with a `.vendor` exists:** the package is already
  forked.
  - If `pkgs check` says the AUR moved past it, offer to run `/pkgs-sync` on
    it first, so the change lands on the current version.
  - If `git status` shows the folder uncommitted, check whether it is still
    the unchanged AUR copy. Clone the AUR repo into the scratchpad and compare
    against `git -C <clone> archive <.vendor commit>`. If it's unchanged, go
    on to step 2.
- **`pkgs/<pkgbase>/` without a `.vendor` exists:** it's one of our own
  packages. Skip to step 3, and bump pkgrel the usual way instead of adding a
  suffix.
- **Not there yet:** if `pacman -Si` finds the package in an official repo,
  stop and say so: `pkgs vendor` handles AUR packages only. Otherwise run
  `pkgs vendor <pkgbase>`.

## 2. Review, then commit the unchanged copy

`makepkg` runs the PKGBUILD's top-level code, so read the PKGBUILD and every
file it ships before running anything from it. Look at where `source=`
downloads come from, the install scripts and hooks, and anything that
downloads and runs code. If something looks off, stop and show the user.

Commit the unchanged copy on its own, as `pkgs: vendor <pkgbase> <version>`
(the version is in `.vendor`), so that `git log -p` shows our change
separately. The user asked for this flow, so commit without asking; the GPG
signature may prompt.

## 3. Make the change

Keep the change minimal. Mark every change of ours with a `# dotfiles: <why>`
comment next to it in the PKGBUILD. `/pkgs-sync` relies on these later to
tell whether the AUR has caught up.

- **Packaging changes** (dependencies, build flags, paths, `source=` entries):
  edit the PKGBUILD.
- **Changes to the program:** make them as a patch file.
  1. Copy `pkgs/<pkgbase>` into the scratchpad.
  2. Extract the source there with
     `SRCDEST=~/.cache/pkgs/src makepkg --nobuild --noprepare`.
  3. In the extracted tree under `src/`, run `git init`, `git add -A` and
     `git commit -qm base`.
  4. Make the change, then write `git diff` to
     `pkgs/<pkgbase>/<short-name>.patch`.
  5. Above the diff, add a line or two saying what the patch fixes and why,
     with a link to any upstream issue. patch ignores leading text.
  6. Add the file to `source=` and apply it in `prepare()`. Follow how the
     PKGBUILD already applies patches; otherwise use
     `patch -Np1 -i "$srcdir/<short-name>.patch"` from the source directory.
  7. Update the checksums with `SRCDEST=~/.cache/pkgs/src updpkgsums`.
     Without `SRCDEST`, the downloads land in the dotfiles.
- **pkgrel:** for a fork's first change, use the AUR's pkgrel plus `.1`
  (`3` becomes `3.1`). Bump the suffix for each later change (`3.2`). Own
  packages bump pkgrel as usual.
- Regenerate `.SRCINFO` with `makepkg --printsrcinfo > .SRCINFO`.

## 4. Build

Never run the build yourself: only the user can (see `pkgs/CLAUDE.md`). Ask
them to run `pkgs build <pkgbase>`, which builds in the clean chroot and
needs YubiKey touches for sudo. Then wait for the result. Never test with
`makepkg -si` on the host. If the build fails, read the logs in
`~/.cache/pkgs/log`, fix the package, and ask the user to build again. If
you're stuck, stop and report.

## 5. Report, commit, and say how to install

Summarize what changed and why, and the new version. Show the diff against
the unchanged copy (`git diff HEAD -- pkgs/<pkgbase>`). Ask once for approval,
then commit as `pkgs: <imperative summary naming the package>`, for example
`pkgs: fix walker crash on empty query`. Then run `qs ipc call pkgs refresh`.

Run `pkgs check` and tell the user which case applies:
- **Older build installed:** the new build appears in the bar's Updates
  drawer, and `yay -Syu` installs it.
- **`stock`:** the installed build ties with ours on version, usually
  chaotic-aur's. `pkgs install <pkgbase>` switches to ours.
- **Not installed:** `yay -S <pkgname>` takes it from `[dotfiles]`.

Offer to run whichever applies; it needs a YubiKey touch.

If the fix would help everyone, suggest sending it upstream (an AUR comment
or an issue in the program's tracker). Once it lands, `/pkgs-sync` drops the
fork.
