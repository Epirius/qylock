{ pkgs, qylock }:
let
  test =
    name:
    pkgs.testers.runNixOSTest {
      name = "qylock-${name}";
      nodes.machine = import ./machine.nix { inherit qylock; };
      testScript = builtins.readFile ./lib.py + builtins.readFile (./. + "/${name}.py");
    };
in
pkgs.lib.genAttrs [
  "launcher"
  "fingerprint"
  "lifecycle"
  "pam"
  "unlock"
] test
