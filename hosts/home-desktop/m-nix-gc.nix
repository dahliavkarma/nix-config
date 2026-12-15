{
  config,
  ...
}:
let
  GiB = 1024 * 1024 * 1024;
in
{
  # space-based gc: delete unreachable store paths only when the SSD runs low
  nix.settings = {
    min-free = 30 * GiB; # if free space on the /nix/store filesystem drops below this while Nix builds or downloads, start a gc
    max-free = 80 * GiB; # that gc stops once this much is free (or no garbage is left)
  };

  # no scheduled nix-collect-garbage on this host; deleting store paths is left to min-free/max-free
  nix.gc.automatic = false;

  # old generations are gc roots, so space-based gc can't free them; this removes them but deletes no store paths
  systemd.services.nix-prune-generations = {
    description = "Delete NixOS generations older than 30 days";
    serviceConfig.Type = "oneshot"; # runs once and exits, like nix-gc.service
    script = "exec ${config.nix.package.out}/bin/nix-env --profile /nix/var/nix/profiles/system --delete-generations 30d"; # never deletes the current generation
    startAt = "monthly"; # adds a timer: 00:00 on the 1st of each month
  };
  systemd.timers.nix-prune-generations.timerConfig.Persistent = true; # if the PC was off at that time, run at the next boot
}
