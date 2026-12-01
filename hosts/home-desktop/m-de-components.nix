{
  config,
  pkgs,
  ...
}:
let
  # login screen in the stylix palette, font and wallpaper
  c = config.lib.stylix.colors.withHashtag;
  sddmTheme = (pkgs.sddm-astronaut.override {
    themeConfig = {
      Background = "${config.stylix.image}";
      Font = config.stylix.fonts.sansSerif.name;
      FontSize = ""; # empty: scale with the screen height
      ScreenWidth = "";
      ScreenHeight = "";
      # the wallpaper is a small painting in the middle: keep the form beside it, unblurred
      FormPosition = "left";
      PartialBlur = "false";

      HeaderTextColor = c.base05;
      DateTextColor = c.base05;
      TimeTextColor = c.base05;
      FormBackgroundColor = c.base00;
      BackgroundColor = c.base00;
      DimBackgroundColor = c.base00;
      LoginFieldBackgroundColor = c.base02; # base01 vanishes against the wallpaper's dark border
      PasswordFieldBackgroundColor = c.base02;
      LoginFieldTextColor = c.base05;
      PasswordFieldTextColor = c.base05;
      UserIconColor = c.base05;
      PasswordIconColor = c.base05;
      PlaceholderTextColor = c.base04;
      WarningColor = c.base08;
      LoginButtonTextColor = c.base00;
      LoginButtonBackgroundColor = c.base0D;
      LoginButtonFocusBorderColor = c.base05; # not upstream: used by the patch below
      SystemButtonsIconsColor = c.base05;
      SessionButtonTextColor = c.base05;
      VirtualKeyboardButtonTextColor = c.base05;
      DropdownTextColor = c.base05;
      DropdownSelectedBackgroundColor = c.base02;
      DropdownBackgroundColor = c.base01;
      HighlightTextColor = c.base05;
      HighlightBackgroundColor = c.base02;
      HighlightBorderColor = c.base0D;
      HoverUserIconColor = c.base0D;
      HoverPasswordIconColor = c.base0D;
      HoverSystemButtonsIconsColor = c.base0D;
      HoverSessionButtonTextColor = c.base0D;
      HoverVirtualKeyboardButtonTextColor = c.base0D;

      AllowEmptyPassword = "true"; # YubiKey login: click "Login" with an empty password, then touch (pam_u2f)
    };
  }).overrideAttrs (old: {
    # upstream only lightens the button by 20% on focus/hover, which is invisible on a light colour:
    # draw an outline instead
    postInstall = (old.postInstall or "") + ''
      input=$out/share/sddm/themes/sddm-astronaut-theme/Components/Input.qml
      chmod u+w "$(dirname "$input")" "$input"
      substituteInPlace "$input" --replace-fail \
        'id: buttonBackground' \
        'id: buttonBackground
                border.width: loginButton.activeFocus || loginButton.hovered ? Math.max(2, root.font.pointSize / 4) : 0
                border.color: config.LoginButtonFocusBorderColor'
    '';
  });
in
{

  ### display manager
  services.xserver.displayManager.startx.enable = true; # enabled for login through tty, otherwise it's just ldm
  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      theme = "sddm-astronaut-theme";
      extraPackages = [ sddmTheme ]; # puts the theme's Qt modules (svg, multimedia, virtual keyboard) on the greeter's path
      settings.Theme = {
        CursorTheme = config.stylix.cursor.name;
        CursorSize = config.stylix.cursor.size * 2; # the greeter runs unscaled; Hyprland uses scale 2
      };
    };
    defaultSession = "hyprland-uwsm";
  };

  ### secrets: KWallet without Plasma
  # Secret Service for apps, the secret portal (m-de-hyprland.nix) and ksshaskpass
  security.pam.services.login.kwallet.enable = true; # unlock with the login password; sddm includes login

  environment.systemPackages = with pkgs; [
    sddmTheme # sddm looks up themes in the system profile
    config.stylix.cursor.package # cursor theme for the greeter, which only sees system icons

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
