{
  hostname,
  ...
}:
let
  bucket = "refinish-unpaired-truck"; # one Backblaze B2 bucket serves all hosts
  region = "eu-central-003"; # from the bucket's endpoint: s3.<region>.backblazeb2.com
in
{
  # Off-site copy, for when the local backup disk is lost along with the machine. Encrypted by
  # restic before upload. Each host has its own repo, password and B2 key, and imports this file
  # from its own m-offsite.nix, which says what to back up.
  #
  # Use: `sudo restic-offsite snapshots`, `sudo restic-offsite restore latest --target /some/dir`
  services.restic.backups.offsite = {
    # restic recommends B2's S3 API over its own B2 backend. Deletes through it only hide files, so
    # the bucket needs a lifecycle rule that removes hidden versions after a while.
    repository = "s3:https://s3.${region}.backblazeb2.com/${bucket}/${hostname}";
    extraOptions = [ "s3.region=${region}" ];
    initialize = true;
    pruneOpts = [
      "--group-by host" # by default, changing paths would leave all older snapshots there forever
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
  };
}
