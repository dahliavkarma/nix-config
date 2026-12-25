{
  lib,
  username,
  ...
}:
{
  imports = [
    ../../common
    ./m-ai.nix
    ./m-boot.nix
    ./m-container.nix
    ./m-lute.nix
    ./m-offsite.nix
    ./m-photos.nix
    ./m-server.nix
    # ./m-v2ray.nix
    ./m-webdav.nix
  ];
  programs.starship.presets = [ "no-nerd-font" ];
  # first directory listing after login comes from a cold cache and can exceed
  # the default 30 ms, which truncates the scan and warns once per shell session
  programs.starship.settings.scan_timeout = 100;

  nix.settings.trusted-users = [ username ];
  nix.settings.auto-optimise-store = lib.mkForce false;
  nix.gc.dates = lib.mkForce "weekly";

  # server on Wi-Fi: power save caused 2–100ms latency jitter
  networking.networkmanager.wifi.powersave = false;

  security.sudo.extraConfig = ''
    Defaults timestamp_timeout=-1
  '';
}
