{
  ...
}:
{
  imports = [
    ../../common
    ../../desktop
    ./m-backup.nix # daily restic backup of home to the HDD
    ./m-boot.nix
    ./m-de-components.nix
    ./m-de-hyprland.nix
    ./mh-dev.nix
    ./m-gaming.nix
    ./m-guitar.nix
    ./m-nix-gc.nix # space-based gc + monthly pruning of old generations
    # ./m-offsite.nix # needs a Storage Box first; steps in common/m-offsite.nix
    ./m-remap.nix
  ];
  environment.sessionVariables.MU_QT_QPA_PLATFORM = "wayland"; # for musescore to run in Wayland with native HiDPI support;
  environment.sessionVariables.QT_QPA_PLATFORM = "wayland"; # for musescore to run in Wayland with native HiDPI support;
  hardware.bluetooth.enable = true;
}
