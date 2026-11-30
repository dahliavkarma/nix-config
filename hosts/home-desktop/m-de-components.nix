{
  pkgs,
  ...
}:
{

  ### display manager
  services.xserver.displayManager.startx.enable = true; # enabled for login through tty, otherwise it's just ldm
  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      theme = "maldives"; # ships with sddm; breeze needs Plasma
    };
    defaultSession = "hyprland-uwsm";
  };

  ### secrets: KWallet without Plasma
  # Secret Service for apps, the secret portal (m-de-hyprland.nix) and ksshaskpass
  security.pam.services.login.kwallet.enable = true; # unlock with the login password; sddm includes login

  environment.systemPackages = with pkgs; [
    kdePackages.kwallet # ksecretd, Secret Service and portal
    kdePackages.kwallet-pam # pam_kwallet_init autostart

    # file manager
    adwaita-icon-theme
    baobab
    bluetuith # bluetooth management
    nautilus
    evince # pdf viewer, generates thumbnail
    loupe # rust-driven photo viewer
    sushi # quick previewer
    totem # video player, generates thumbnail
  ];
  programs.gdk-pixbuf.modulePackages = [ pkgs.librsvg ]; # SVG icons in unwrapped GTK apps (Plasma used to set this)
  programs.nautilus-open-any-terminal = {
    enable = true;
    terminal = "kitty";
  };
  services.gvfs.enable = true; # trash, network locations and phones in nautilus

  services.udisks2 = {
    enable = true;
  };

  programs.ssh = {
    askPassword = "${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass";
  };

  services.blueman = {
    enable = true;
  };

}
