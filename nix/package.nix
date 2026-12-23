{
  lib,
  stdenvNoCC,
  makeWrapper,
  quickshell,
  qt6,
  coreutils,
  findutils,
  gnused,
  hyprland,
  systemd,
  util-linux,
  # Fonts that can't be committed, by theme: { <theme> = [ ./font.ttf ]; }.
  # Each theme loads the first font in its font/ folder.
  fonts ? { },
  # Fingerprint unlock beside the password, through the qylock-fprint PAM
  # service (which the system must provide: pam_fprintd only).
  fingerprint ? false,
}:
let
  qtModules = with qt6; [
    qt5compat
    qtmultimedia
    qtsvg
  ];
in
stdenvNoCC.mkDerivation {
  pname = "qylock";
  version = "0-unstable";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../lock
      ../themes
    ];
  };

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/qylock $out/bin
    cp -r lock themes $out/share/qylock/
    chmod -R u+w $out/share/qylock/themes

    ${lib.concatStrings (
      lib.mapAttrsToList (theme: files: ''
        [ -d $out/share/qylock/themes/${theme} ] || { echo "fonts: no theme ${theme}"; exit 1; }
        mkdir -p $out/share/qylock/themes/${theme}/font
        ${lib.concatMapStrings (f: ''
          cp ${f} "$out/share/qylock/themes/${theme}/font/${baseNameOf f}"
        '') files}
      '') fonts
    )}

    # Video needs Qt Multimedia's backend plugin, not only its QML module.
    # hyprctl (shell.qml asks it whether the session is still locked) goes
    # last: the user's own matches the Hyprland that's running.
    makeWrapper $out/share/qylock/lock/qylock $out/bin/qylock \
      --prefix PATH : ${
        lib.makeBinPath [
          quickshell
          coreutils
          findutils
          gnused
          systemd
          util-linux
        ]
      } \
      --suffix PATH : ${lib.makeBinPath [ hyprland ]} \
      --prefix QML2_IMPORT_PATH : ${lib.makeSearchPath "lib/qt-6/qml" qtModules} \
      --prefix QT_PLUGIN_PATH : ${lib.makeSearchPath "lib/qt-6/plugins" qtModules} \
      ${lib.optionalString fingerprint "--set-default QYLOCK_FINGERPRINT 1"}

    runHook postInstall
  '';

  meta = {
    description = "A Quickshell lock screen with animated themes, for Hyprland";
    license = lib.licenses.gpl3Only;
    mainProgram = "qylock";
    platforms = lib.platforms.linux;
  };
}
