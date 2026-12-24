{
  config,
  ...
}:
let
  local = config.services.restic.backups.home; # see m-backup.nix
  # KiB/s, about half the upload speed (34 Mbit/s in Dec 2026). A missed backup runs right after
  # boot or resume, and without a limit it would slow down everything else on the connection.
  uploadLimit = "--limit-upload 2048";
in
{
  imports = [ ../../common/m-offsite.nix ];

  sops.secrets."restic-offsite-password".sopsFile = ./secrets.yaml;
  # AWS_ACCESS_KEY_ID=… and AWS_SECRET_ACCESS_KEY=…
  sops.secrets."restic-offsite-b2-key".sopsFile = ./secrets.yaml;

  # the same files as the local backup, plus the folders on the HDD worth keeping
  services.restic.backups.offsite = {
    paths = local.paths ++ [
      # ~/Documents and ~/Library link to these; restic saves a link itself, not what it points to
      "/data/Documents"
      "/data/Library"
    ];
    inherit (local)
      exclude
      inhibitsSleep
      progressFps
      ;
    extraBackupArgs = local.extraBackupArgs ++ [ uploadLimit ];
    pruneOpts = [ uploadLimit ]; # added to the ones in common/m-offsite.nix; pruning uploads too
    passwordFile = config.sops.secrets."restic-offsite-password".path;
    environmentFile = config.sops.secrets."restic-offsite-b2-key".path;
    timerConfig = {
      OnCalendar = "01:00";
      Persistent = true;
    };
  };
  # after a boot or resume both backups can be due at once; do the local one first
  systemd.services.restic-backups-offsite.after = [ "restic-backups-home.service" ];
  # Don't run without the HDD: restic skips missing paths without an error, and those snapshots
  # would slowly replace the ones that still have the HDD's files.
  systemd.services.restic-backups-offsite.unitConfig.RequiresMountsFor = [ "/data" ];
}
