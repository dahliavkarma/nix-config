{
  config,
  pkgs,
  username,
  ...
}:
{
  imports = [ ../../common/m-offsite.nix ];

  sops.secrets."server/restic/offsite-password" = { };
  sops.secrets."server/restic/offsite-b2-key" = { }; # AWS_ACCESS_KEY_ID=… and AWS_SECRET_ACCESS_KEY=…

  # Nextcloud is not in here: its database can't be copied safely while it runs. Turn on the backup
  # in its admin panel, then add that backup's directory to paths.
  services.restic.backups.offsite = {
    passwordFile = config.sops.secrets."server/restic/offsite-password".path;
    environmentFile = config.sops.secrets."server/restic/offsite-b2-key".path;
    paths = [
      "/var/lib/immich" # includes the database dumps Immich makes every night
      "/var/lib/open-webui"
      "/home/${username}/lute/data"
      "/mnt/backup/lute" # Lute's own database backups
    ];
    exclude = [
      "/var/lib/immich/thumbs"
      "/var/lib/immich/encoded-video"
      # the live database can change halfway through; the copy made below is backed up instead
      "/var/lib/open-webui/webui.db*"
      # speech and embedding models, downloaded again when missing
      "/var/lib/open-webui/cache/whisper"
      "/var/lib/open-webui/cache/embedding"
    ];
    # To restore Open WebUI, move backup/webui.db back to webui.db.
    backupPrepareCommand = ''
      set -e
      mkdir -p /var/lib/open-webui/backup
      ${pkgs.sqlite}/bin/sqlite3 /var/lib/open-webui/webui.db ".backup /var/lib/open-webui/backup/webui.db"
    '';
    timerConfig = {
      OnCalendar = "05:00"; # after the local Immich backup at 04:00
      Persistent = true;
    };
  };
  systemd.services.restic-backups-offsite.onFailure = [ "ntfy-failure@%N.service" ];
}
