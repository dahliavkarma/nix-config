{
  ...
}:
{
  imports = [
    ../../common
    ./m-ai.nix
    ./m-boot.nix
    ./m-container.nix
    ./m-lute.nix
    # ./m-offsite.nix # needs a Storage Box first; steps in common/m-offsite.nix
    ./m-photos.nix
    ./m-server.nix
    # ./m-v2ray.nix
    ./m-webdav.nix
  ];
  programs.starship.presets = [ "no-nerd-font" ];

  # server on Wi-Fi: power save caused 2–100ms latency jitter
  networking.networkmanager.wifi.powersave = false;

  security.sudo.extraConfig = ''
    Defaults timestamp_timeout=-1
  '';
}
