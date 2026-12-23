# PLAN.md: qylock fork, state and next steps

Handoff notes for whoever continues this. The goal: random animated lock
screens on Felix's NixOS laptop (`xps`, Hyprland 0.57 with a Lua config),
replacing hyprlock. This repo is a private fork of
[Darkkal44/qylock](https://github.com/Darkkal44/qylock) (GPL-3.0), cut down to
the Quickshell lock screen; the NixOS side lives in alv-nix
(`~/.config/nix`, see its `PLAN.md`, section "Lock screen").

Work style Felix wants: atomic conventional commits (`type(scope): msg`,
lowercase, imperative), commit locally, **never push without asking**, show
changes and wait for an OK before committing in alv-nix. Keep testing light:
run the existing VM tests before a commit; don't build new test
infrastructure.

## Where things are

`main` (pushed up to the ninesols removal; the rest is local until Felix
says to push):

- Removed: the themes Felix doesn't want, the installers, upstream's Nix
  packaging, the gallery, `.github/`, the X11 fallback, every SDDM shim.
  Audio stripped from the videos.
- `flake.nix` + `nix/package.nix`: `packages.x86_64-linux.default`, with a
  `fingerprint` argument (sets `QYLOCK_FINGERPRINT=1`); no `fonts` one,
  every font is committed. nixpkgs pinned to alv-nix's revision.
- `lock/qylock`: the launcher (random theme, never the last one again;
  `--theme`, `--grace`, `--preview`; bad arguments exit 2).
- `lock/shell.qml`: the session lock, grace, the fingerprint hint, the
  arrow cursor wherever a theme sets none.
- `lock/Lock.qml`: what themes get as `lock` (header comment: `unlock()`,
  `succeeded`/`failed`, `user` (the login name), `now` (a Date, every
  second: clocks bind to it), `background` (a Component playing the
  theme's `bg.mp4`, for a Loader); `fingerprint` is the shell's). Themes
  mark their password field `focus: true` and never take focus themselves
  (only on a click): the shell gives focus through `focus: true` down its
  loaders, which is what lets grace hand the keys back. Themes clear the
  field on Enter. No user/session pickers, no power buttons (Felix's call).
- `themes/<name>/`: `Main.qml`, `bg.mp4` or `bg.png`, the font in `font/`
  (loaded by its file name), `preview.jpg` (the README's gallery). No
  config file.
- `lock/Fingerprint.qml`: a second PAM conversation on `qylock-fprint`
  (from `/etc/pam.d`, alv-nix declares it: `auth required pam_fprintd.so`;
  `required` so pam_fprintd's own result comes through). Rounds without a
  match count (3, then only the password); errors (timeout, no reader,
  suspend) retry with backoff, forever.
- `nix/tests/`: VM tests (`checks.x86_64-linux.{fingerprint,launcher,
  lifecycle,pam,unlock}`).

15 themes, each with its font. `nix/tests/unlock.py` types a wrong and
then the right password into every one.

## Next steps

1. ~~Commit the launcher without `--grace`.~~ Done.
2. ~~alv-nix integration~~ Done (alv-nix `PLAN.md`, "Lock screen", has
   what Felix still tests on the laptop).
3. ~~Port the themes to the `lock` object, delete the shims, bring back
   `--grace`.~~ Done.
4. ~~Fingerprint~~ Done, from upstream PR #105 adapted (see above). Only
   checked in the VM with stand-in PAM modules: the real reader is
   Felix's to try.
5. Later, maybe: show the theme on one monitor only (video is decoded per
   monitor); upstream PR #97 (`omarchy-orbital` theme, could follow Omarchy
   colors).

## Security fixes made (keep them when changing the lock)

Exit status contract (`lock/shell.qml`): 0 = unlocked (by us or another
lock client) or the compositor refused the lock; 1 = failed, possibly with
the session left locked. alv-nix falls back to hyprlock on non-zero.

- Theme fails to load → exit 1, session stays locked (another client takes
  over thanks to `misc:allow_session_lock_restore`). Was: black lock, no
  password field.
- Unlock, then quit 200 ms later: exiting in the same tick as
  `locked = false` could leave Hyprland's "lockscreen crashed" screen.
- With `allow_session_lock_restore` on, Hyprland never refuses a second lock
  client (it either silently takes the session over or ignores it forever)
  and never tells the first. So: `flock` on `$XDG_RUNTIME_DIR/qylock.lock`
  in the launcher; once the lock is confirmed the shell polls `hyprctl
  locked` every 2 s and exits if someone else unlocked; not confirmed
  within 10 s → exit 1. Never use "is a lock process running?" as the
  single-instance check: a stray process would make later locks no-ops.
- Wayland session lock only; the X11 path drew ordinary windows.
- Own PAM service `qylock` (no `nullok`), always the session's user (the
  theme's user argument is ignored). Empty Enter ignored; 30 s without an
  answer fails the check. Quickshell's `PamContext` reports errors as
  `completed(Error)`, don't also handle `error`.
- A check is never aborted for a newer password: `abort()` kills the PAM
  process, fail delay (2 s in pam_unix, the only thing slowing guessing:
  no faillock) included. The newest password typed meanwhile waits and is
  checked when the running check fails.
- A PAM prompt after the password gets an empty answer (handled on every
  `pamMessage`: `responseRequiredChanged` stays quiet for a prompt after a
  prompt), so PAM fails by itself, with its fail delay; aborting would
  skip it.
- PAM can't start (no `/etc/pam.d/qylock`) → exit 1, session stays locked,
  so the caller's fallback runs instead of a lock no password opens. The
  launcher checks for `/etc/pam.d/qylock` first and exits 1 before locking.
- Grace is checked against the wall clock on input (Qt's timers stop in
  suspend; a clock set back ends grace too); the timer only ends it
  without input.
- The single-instance `flock` (fd 9) is held by the launcher, which stays
  quickshell's parent (`setpriv --pdeathsig TERM`, so quickshell dies with
  it) and starts it without fd 9: a PAM child outliving quickshell would
  otherwise keep the lock and turn every later qylock into a no-op. The
  theme is remembered only once this qylock holds the lock.
- Live reload off (`settings.watchFiles: false`): a reload would start
  over, `authenticated` reset, grace again.
- hyprctl on the wrapper's PATH, as a suffix (the user's own, matching
  the running Hyprland, wins): `shell.qml` needs it to notice another
  client unlocking, and the caller's PATH (hypridle's) may lack it.
- No `killall hyprlock`, no `loginctl unlock-session`.

## Testing (VM)

`nix build .#checks.x86_64-linux.<test>` (about 1–2 min each; needs KVM).
Alice (password `foobar`) logs into a bare Hyprland on llvmpipe; `hyprctl
--instance 0 locked` says whether the session is locked; `nix/tests/lib.py`
has the helpers. Gotchas learned the hard way:

- `pgrep -f pattern` matches its own `bash -c` command line: use
  `'[q]uickshell -p'`.
- A failed sandbox build keeps no screenshots. Build
  `.#checks.x86_64-linux.<test>.driver` and run
  `./result/bin/nixos-test-driver --output_directory <dir>` outside the
  sandbox; the driver bakes the test script in, so rebuild it after edits.
- Pointer input doesn't reach Hyprland in the VM (QEMU `mouse_move`,
  `wlrctl` both failed); only keys work. Don't spend time on it.
- Keys typed in the first second or two after the lock shows can be lost
  (the surface isn't focused yet): sleep a few seconds before typing.
- `nix/tests/fingerprint.py` writes `/etc/pam.d/qylock-fprint` itself
  (`pam_exec` + `sleep` for a matching finger, `pam_deny` for none).
- Headless theme screenshots without a VM: sway with
  `WLR_BACKENDS=headless`, `qylock --preview`, `grim`; `wtype -s 500 -d 80`
  to type (without the delays keys are lost).
- `machine.sleep()` takes int or `timedelta`, not float (type check).
- Hyprland shows a "started without start-hyprland" notice; harmless.
- Theme videos need Qt Multimedia's plugin path (`QT_PLUGIN_PATH`), not only
  its QML import path; the package wrapper sets both.

## Reference

- Upstream PRs reviewed: #105 fingerprint (take, adapted), #102 PAM fixes
  (taken, except its `pgrep` guard and double `loginFailed`), #97
  omarchy-orbital (maybe later); the rest not relevant.
- Quickshell 0.3.2 source at alv-nix's pin:
  `nix build --no-link --print-out-paths --impure --expr '(builtins.getFlake
  "/home/fk/.config/nix").nixosConfigurations.xps.pkgs.quickshell.src'`.
  Useful: `src/services/pam/qml.cpp`, `src/wayland/session_lock/`.
- Hyprland lock handling: `src/managers/SessionLockManager.cpp` in
  `pkgs.hyprland.src`.
