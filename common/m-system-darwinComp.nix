{
  lib,
  pkgs,
  stateVersion,
  system,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    bat
    eza
    nh
    nixd
    nixfmt
    p7zip
    parallel
    ripgrep-all
    tldr
    unzip
    vim
    wget
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.gc = {
    automatic = lib.mkDefault true; # default for every host; a host can switch it off with a plain `= false`
    options = "--delete-older-than 14d";
  };
  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = system;
  system.stateVersion = stateVersion;
}
