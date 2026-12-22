{
  config,
  ...
}:
let
  local = config.services.restic.backups.home; # see m-backup.nix
in
{
  imports = [ ../../common/m-offsite.nix ];

  sops.secrets."restic-offsite-password".sopsFile = ./secrets.yaml;

  # the same files as the local backup, sent off-site
  services.restic.backups.offsite = {
    inherit (local)
      paths
      exclude
      extraBackupArgs
      inhibitsSleep
      progressFps
      ;
    passwordFile = config.sops.secrets."restic-offsite-password".path;
    timerConfig = {
      OnCalendar = "01:00";
      Persistent = true;
    };
  };
  # after a boot or resume both backups can be due at once; do the local one first
  systemd.services.restic-backups-offsite.after = [ "restic-backups-home.service" ];
}
