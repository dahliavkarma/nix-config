{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    inputs.xremap-flake.nixosModules.default
    ./m-ime.nix
    ./m-io.nix # printer, scanner, xserver, keyboard
    ./m-looks.nix
    ./m-remap.nix
    ./m-yubikey.nix # touch notifications
    # ./m-work.nix
  ];
  programs.localsend = {
    enable = true; # firewall is opened automatically
    # TEMP (2026-12-08): nixpkgs-unstable's localsend wrapper has a broken LD_LIBRARY_PATH
    # (literally-quoted zlib path + unexpanded '$out'), so it dies with
    # "libz.so.1: cannot open shared object file". Fixed on nixpkgs master in
    # 8536543387 + 244096e7dc. Drop this override once nixpkgs-unstable includes them.
    package = pkgs.symlinkJoin {
      name = "localsend-fixed-${pkgs.localsend.version}";
      paths = [ pkgs.localsend ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/localsend_app \
          --prefix LD_LIBRARY_PATH : ${lib.getLib pkgs.zlib}/lib:${pkgs.localsend}/app/localsend/lib
      '';
    };
  };
  environment.systemPackages = with pkgs; [
    #   bitwarden # Don't even bother.
    yubioath-flutter
    yubikey-manager
  ];
}
