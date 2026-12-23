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

Committed on `main` (not pushed), oldest first:

- Removed: 19 themes Felix doesn't want, the installers (`sddm.sh`, `qt5.sh`,
  `quickshell.sh`), upstream's Nix packaging, the gallery (`Assets/`),
  `.github/`, the unused `QtGraphicalEffects` shim, the X11 fallback, the
  shim's session lookup. Audio stripped from all videos (no re-encode).
- `flake.nix` + `nix/package.nix`: `packages.x86_64-linux.default`, with a
  `fonts` argument (`{ <theme> = [ ./file.ttf ]; }`, copied into
  `themes/<theme>/font/`). nixpkgs pinned to alv-nix's revision.
- `nix/tests/`: VM tests (`checks.x86_64-linux.{unlock,lifecycle,pam}`, and
  `launcher` once committed).
- `fix: make the lock's lifecycle fail closed` and `fix: check passwords
  with a qylock PAM service` (details under "Security fixes" below).
- Renamed `quickshell-lockscreen/` → `lock/`, `lock.sh` → `lock/qylock`,
  `lock_shell.qml` → `lock/shell.qml`.

**Uncommitted in the working tree:** the new launcher (`lock/qylock`:
`--theme`, random theme by default never repeating the last one,
`--preview`, `--grace`, argument checks), grace and preview in
`lock/shell.qml`, `findutils`/`gnused` in the package, test updates and
`nix/tests/launcher.py`. Everything passes except grace after it ends (see
step 1).

25 themes remain. Only `star-rail` is missing its font (DIN Next, one
`.ttf`; Felix supplies it through alv-nix). Upstream's other proprietary
fonts belonged to removed themes.

## Next steps, in order

1. **Commit the launcher without `--grace`.** Remove grace from
   `lock/qylock` (option, `QYLOCK_GRACE`), from `lock/shell.qml` (`inGrace`,
   `graceSeconds`, the grace MouseArea, `Keys.onPressed`, the
   `activeFocusItem` watcher, `themeFocus`) and the two grace subtests in
   `nix/tests/launcher.py`. Keep random, `--theme`, `--preview`. Run
   `launcher`, `lifecycle`, `pam`, `unlock`; commit as
   `feat: pick a random theme, add --theme and --preview`.
   Why grace is dropped for now: during grace the theme is disabled, and
   themes focus their own password field on a timer (`sword`: 300 ms). Keys
   during grace work (the shell takes focus back), but after grace typing
   doesn't reach the password field. The theme port (step 3) gives the
   shell control of focus, which is where grace belongs. Until then the idle
   lock in alv-nix stays `hyprlock --grace 5`.
2. **alv-nix integration**: see alv-nix `PLAN.md`, "Lock screen". Then Felix
   tries it on the laptop. Things only checkable there: fingerprint
   (hyprlock fallback), lid close + suspend shows the lock on resume (not
   the desktop), video CPU/battery while locked with screens off, several
   monitors.
3. **Port the themes to a Quickshell-native API and delete the shims**
   (agreed in principle; do after Felix has used it). Replace
   `lock/shim/SddmShim.qml` and `lock/imports/` (`SddmComponents`,
   `QtMultimedia`) with one object themes get, e.g. `lock`:
   `lock.unlock(password)`, signals `succeeded`/`failed`, `lock.busy`,
   `lock.config` (`theme.conf`), later `lock.fingerprint`. Per theme: drop
   user/session pickers, the hidden `userHelper`/`sessionHelper` ListViews,
   power buttons (Felix's call; reboot/poweroff from a lock screen were
   questioned), `TextConstants`; clear the password field after Enter (now
   it keeps the text, so a second try appends); let the shell decide
   focus. The 10 `pixel-*` themes and the 3 `clockwork/*` variants share
   most code. One commit per theme or family. Then bring back `--grace`.
   Also: replace the shim's XHR `theme.conf` loading with Quickshell's
   `FileView` and drop `QML_XHR_ALLOW_FILE_READ`. Check each ported theme
   with `qylock --preview --theme <name>`.
4. **Fingerprint** (after the port): take upstream PR #105
   (`gh pr diff 105 -R Darkkal44/qylock`), a second `PamContext` running
   `pam_fprintd` beside the password one. Changes: PAM service
   `qylock-fprint` from `/etc/pam.d` (declared in alv-nix with the absolute
   `pam_fprintd.so` path), not the repo's `pam.d/`; on/off from an env var
   alv-nix sets instead of probing `fprintd-list`; don't give up for good
   after 5 errors (suspend makes fprintd error). alv-nix's
   `fingerprint-wake` service (D-Bus `VerifyStatus`) already works for any
   fprintd client.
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
  theme's user argument is ignored). New password replaces one in flight;
  empty Enter ignored; fails instead of hanging on PAM start failure, a
  second prompt, or 30 s without an answer. Quickshell's `PamContext`
  reports errors as `completed(Error)`, don't also handle `error`.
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
- Some themes don't take a password typed right after locking (intro
  animations, e.g. `field`); tests use `sword` and `pixel-dusk-city`.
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
