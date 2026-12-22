{
  description = "qylock: a Quickshell lock screen for Hyprland";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system}.default = pkgs.callPackage ./nix/package.nix { };

      # VM tests: Hyprland on software rendering, locked and unlocked through
      # real (virtual) input. `nix build .#checks.x86_64-linux.<name>`, or
      # `.driverInteractive` to poke at the VM.
      checks.${system} = import ./nix/tests {
        inherit pkgs;
        qylock = self.packages.${system}.default;
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
