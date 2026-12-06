---
name: pkgs-sync
description: Bring forked AUR packages in ~/.dotfiles/pkgs up to date with the AUR, either by rebasing our changes onto the new AUR version or by dropping the fork once the AUR has them. Use when `pkgs check` or the bar's Packages drawer reports a fork as behind or gone, or when asked to update, sync or rebase a forked package.
argument-hint: "[pkgbase...]"
allowed-tools: Bash(pkgs check) Bash(pkgs check *) Bash(git ls-remote *) Bash(git clone *)
---

# Sync forked AUR packages

Read `pkgs/CLAUDE.md` first: it covers the layout, `.vendor` and the pkgrel
suffix rule.

Targets: `$ARGUMENTS`. If none are given, run `pkgs check` and take every fork
whose status is `behind` or `gone`. If there are none, say so and stop.

Work in the session scratchpad. Never clone or extract into the dotfiles.

## For each package

1. **Collect the three versions.** Clone `https://aur.archlinux.org/<pkgbase>.git`
   into the scratchpad. `.vendor`'s `commit` is the **base**, the AUR state
   the fork was copied from. **Theirs** is the clone's `HEAD`. **Ours** is
   `pkgs/<pkgbase>/`. Export the base next to it
   (`git -C <clone> archive <commit> | bsdtar -xf - -C <base-dir>`) and get:
   - the upstream change: `git -C <clone> diff <commit> HEAD`, plus
     `git log <commit>..HEAD` for the maintainer's reasons;
   - our change: `git diff --no-index <base-dir> pkgs/<pkgbase>`.

   Leave `.vendor`, `.gitignore` (vendoring strips it) and `.SRCINFO`
   (regenerated) out of both comparisons. Our changes carry `# dotfiles:`
   comments in the PKGBUILD, and each patch says at its top what it fixes and
   why: use these to judge whether upstream has caught up. If the base commit is gone from the
   clone because history was rewritten, say so and compare against the AUR
   version in `.vendor`'s `version` instead.

2. **Review the upstream change before running anything from it**, the way
   yay's diff menu is meant to be used. Look for:
   - new or changed `source=` URLs;
   - checksums that change without a version change;
   - new install scripts or hooks;
   - code at the PKGBUILD's top level;
   - anything that downloads and runs code.

   If something looks off, stop and show the user.

3. **Classify the package:**
   - **Gone**: the AUR has no such package any more. Check whether it moved
     into an official repo (`pacman -Si <pkgname>`). Propose `pkgs drop
     <pkgbase>`, and say whether our change still matters for the official
     package.
   - **Absorbed**: upstream now has every change of ours, apart from the
     pkgrel suffix.
     - PKGBUILD and file changes: absorbed when the merge in step 4 comes out
       identical to theirs.
     - Patches against the program's source: absorbed when the new source
       already contains them. Extract it in a scratch copy of theirs with
       `makepkg --nobuild --noprepare` (only after step 2). The patch is in
       when `patch -p1 -R --dry-run` (or `git apply -R --check`) succeeds.
       Read the upstream changelog for the fix as well.

     Propose `pkgs drop <pkgbase>`.
   - **Partly absorbed**: remove the absorbed parts, then rebase the rest
     (step 4).
   - **Still needed**: rebase (step 4).

4. **Rebase:** the new fork is theirs plus our remaining changes.
   - Merge each file three ways: `git merge-file -p <ours> <base> <theirs>`.
     Resolve conflicts by understanding both sides; never just take one side.
   - Set `pkgrel` to theirs plus `.1` (upstream `3` becomes `3.1`).
   - Refresh patch files that no longer apply against the new source,
     extracted as in step 3. Update `source=` and the checksums when a patch
     file changes or is removed.
   - Regenerate `.SRCINFO` with `makepkg --printsrcinfo > .SRCINFO`.
   - Rewrite `.vendor`: `commit=` theirs' full sha, `version=` theirs'
     version. Keep its comment line.

5. **Build:** never run it yourself: only the user can (see
   `pkgs/CLAUDE.md`). Ask them to run `pkgs build <pkgbase>`, which builds in
   the clean chroot and needs YubiKey touches for sudo. Then wait for the
   result. If the build fails, read the logs in `~/.cache/pkgs/log`, fix the
   package, and ask the user to build again. If you're stuck, stop and report.

6. **Report, then commit.** For each package, summarize what upstream
   changed, what happened to our changes (kept, merged or absorbed) and the
   new version. Show the diff of `pkgs/<pkgbase>`. Ask once for approval, then
   commit; the GPG signature may prompt:
   - after a rebase: `pkgs: rebase <pkgbase> onto AUR <version>`
   - after a drop: `pkgs: drop <pkgbase> fork, the AUR has the fix` (or
     `…, gone from the AUR`)

   Then run `qs ipc call pkgs refresh`.

Never install or upgrade packages yourself.
- A rebased build shows up as a normal update in the bar's Updates drawer.
- After a drop, the user gets the stock build back with `yay -S <pkgnames>`.
  Offer to run it; it needs a YubiKey touch.
