# A VM with alice (password "foobar") logged in on tty1 into a bare Hyprland,
# on software rendering.
{ qylock }:
{ pkgs, modulesPath, ... }:
{
  imports = [ "${modulesPath}/../tests/common/user-account.nix" ];

  services.getty.autologinUser = "alice";
  programs.hyprland.enable = true;
  programs.bash.loginShellInit = ''
    if [ "$(tty)" = /dev/tty1 ]; then
      Hyprland --config /etc/hypr-test.lua >/tmp/hyprland.log 2>&1
    fi
  '';
  environment.etc."hypr-test.lua".text = ''
    hl.config({
      misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        allow_session_lock_restore = true,
      },
      ecosystem = { no_update_news = true, no_donation_nag = true },
    })
  '';

  # hyprlock: another lock client, to take the session over.
  environment.systemPackages = [
    qylock
    pkgs.hyprlock
  ];
  security.pam.services.hyprlock = { };
  security.pam.services.qylock = { };
  fonts.packages = [ pkgs.dejavu_fonts ];

  virtualisation = {
    memorySize = 4096;
    cores = 4;
    resolution = {
      x = 1280;
      y = 800;
    };
    # Hyprland needs KMS; virtio-gpu gives it one (rendered by llvmpipe).
    qemu.options = [ "-vga none -device virtio-gpu-pci,xres=1280,yres=800" ];
  };
}
