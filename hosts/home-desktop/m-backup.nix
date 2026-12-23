{
  config,
  username,
  ...
}:
let
  home = "/home/${username}";
in
{
  # Root is one LVM volume across two SSDs with no redundancy: if either dies, everything on
  # it is gone. Keep daily restic snapshots of home on the 16 TB HDD at /data.

  # Repo password: encrypted in ./secrets.yaml to both desktop YubiKeys and this host's SSH
  # host key (see .sops.yaml). sops-nix decrypts it at boot to /run/secrets/restic-home-password,
  # owned by root, mode 0400. With the SSDs gone, either YubiKey still decrypts it from GitHub.
  sops.secrets."restic-home-password".sopsFile = ./secrets.yaml;

  services.restic.backups.home = {
    repository = "/data/backup/restic-home"; # where snapshots go: a local repo on the HDD
    initialize = true; # if there's no repo there yet, `restic init` one before backing up
    passwordFile = config.sops.secrets."restic-home-password".path; # key that encrypts the repo
    paths = [ home ]; # what to back up
    # Patterns starting with / are absolute paths; patterns without one match a file or
    # directory of that name at any depth.
    exclude = [
      "${home}/.cache" # app caches, rebuilt on demand
      "${home}/.local/share/Steam" # Steam client and its default library (~107 GB of games)
      "${home}/.local/share/Trash" # trash
      # Mount point for network drives and phones, which not even root may read. Without this, restic
      # reports an error, and the job stops before it removes old snapshots.
      "${home}/.gvfs"
      # build output and dependency caches
      "node_modules"
      ".next"
      ".nuxt"
      ".svelte-kit"
      ".turbo"
      ".parcel-cache"
      ".venv"
      "__pycache__"
      "${home}/.local/share/baloo" # KDE file-search index, rebuilt automatically
      "${home}/.local/share/umu" # runtime umu-launcher downloads for Proton games
      "${home}/.config/heroic/tools" # Proton/DXVK builds Heroic downloads
      # Electron apps' Chromium caches (Discord, VSCodium, Obsidian, Bitwarden, ...)
      "${home}/.config/*/Cache"
      "${home}/.config/*/Code Cache"
      "${home}/.config/*/GPUCache"
    ];
    extraBackupArgs = [
      "--one-file-system" # never descend into another mount under home (symlinks are stored as links anyway)
      "--exclude-caches" # skip directories marked with a CACHEDIR.TAG file (~/.gradle caches, ~/.cargo/registry, Rust target/)
    ];
    timerConfig = {
      OnCalendar = "daily"; # every day at 00:00 (missed while suspended: runs right after resume)
      Persistent = true; # missed while powered off: runs once as soon as the PC boots
    };
    # after each backup, `restic forget --prune` drops all other snapshots and frees their space
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
    # Hold off suspend while a backup runs. Otherwise restic could spin the HDD back up after the
    # pre-suspend park in m-boot.nix, and S3 would cut its power with the heads loaded.
    inhibitsSleep = true;
    progressFps = 0.1; # log a progress line every 10 s (restic is silent without a terminal)
  };

  # The backup requires the /data mount and starts after it. If the HDD is missing, the mount
  # fails and the backup with it, so `initialize` can never create a repo in the empty /data
  # mountpoint on the SSD.
  systemd.services.restic-backups-home.unitConfig.RequiresMountsFor = [ "/data" ];
}
