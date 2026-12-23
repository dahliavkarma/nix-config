{
  pkgs,
  ...
}:
{
  imports = [
    ./mh-browser.nix
    ./mh-looks.nix
    ./mh-shell.nix
  ];
  home.packages = with pkgs; [
    anki
    audacity_3
    calibre # has useful plugins, do not uninstall
    discord
    ffmpeg
    gimp
    google-chrome
    motrix
    mpv
    musescore
    nextcloud-client
    pinta
    python3
    # siyuan
    tor-browser
    vscodium # remember to install Nix IDE and Catppuccin Icons
    yt-dlp
    zoom-us
  ];
  services.copyq = {
    enable = true;
    forceXWayland = false;
  };
}
