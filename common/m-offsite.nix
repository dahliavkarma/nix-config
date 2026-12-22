{
  hostname,
  ...
}:
let
  storageBox = "u000000"; # username of the Hetzner Storage Box; the same box serves all hosts
  server = "${storageBox}.your-storagebox.de";
in
{
  # Off-site copy, for when the local backup disk is lost along with the machine. Encrypted by
  # restic before upload. Each host has its own repo and password, and imports this file from its
  # own m-offsite.nix, which says what to back up.
  #
  # Setup:
  #   1. Create a Storage Box at Hetzner. Enable "SSH support" and "External reachability", and add
  #      both hosts' SSH host keys (public halves are in m-network.nix).
  #   2. Set storageBox above.
  #   3. Add each host's repo password with sops; the names are in the hosts' m-offsite.nix.
  #   4. Uncomment ./m-offsite.nix in the hosts' default.nix and rebuild.
  #
  # Use: `sudo restic-offsite snapshots`, `sudo restic-offsite restore latest --target /some/dir`
  assertions = [
    {
      assertion = storageBox != "u000000";
      message = "common/m-offsite.nix: set storageBox to the username of your Storage Box";
    }
  ];

  services.restic.backups.offsite = {
    repository = "sftp://${storageBox}@${server}:23/${hostname}";
    initialize = true;
    # log in with this machine's SSH host key, so there's no extra key to look after
    extraOptions = [
      "sftp.args='-i /etc/ssh/ssh_host_ed25519_key -o IdentitiesOnly=yes -o BatchMode=yes -o ServerAliveInterval=60'"
    ];
    pruneOpts = [
      "--group-by host" # by default, changing paths would leave all older snapshots there forever
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
  };

  # Hetzner uses one host key for all Storage Boxes. Its fingerprint is published at
  # https://docs.hetzner.com/storage/storage-box/general/
  programs.ssh.knownHosts."[${server}]:23".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIICf9svRenC/PLKIL9nk6K/pxQgoiFC41wTNvoIncOxs";
}
