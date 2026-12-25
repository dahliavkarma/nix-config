{
  pkgs,
  ...
}:
let
  # AMD chipset USB controller that carries the AX200 Bluetooth (usb 1-7). Matched by
  # PCI ID because its address has moved (01:00.0 until Nov 2026, 02:00.0 since).
  forChipsetXhci = body: ''
    for dev in /sys/bus/pci/devices/*; do
      [ "$(cat "$dev/vendor"):$(cat "$dev/device")" = 0x1022:0x43bc ] || continue
      ${body}
    done
  '';
in
{

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ahci"
    "usb_storage"
    "usbhid"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ "dm-snapshot" ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.kernelParams = [
    "amdgpu.sg_display=0" # may or may not solve screen flickering
    # idle hard freezes since 2026-05, some ending in amdgpu SMU hangs ("Failed to disable gfxoff!"):
    # default mask 0xfff7bfff minus PP_GFXOFF_MASK (0x8000) keeps the GPU out of GFXOFF
    "amdgpu.ppfeaturemask=0xfff73fff"
    "panic=10" # reboot 10 s after a panic instead of hanging forever
    "usbhid.mousepoll=2" # fix stutter in some games
    # compressed swap cache in RAM in front of the swapfile (kernel default compressor is zstd)
    "zswap.enabled=1"
    # write cold pages out to the swapfile under memory pressure, instead of only once the pool is full
    "zswap.shrinker_enabled=1"
  ];
  # turn detected lockups into panics, so efi-pstore saves the kernel log
  # (systemd-pstore archives it to /var/lib/systemd/pstore on the next boot)
  boot.kernel.sysctl = {
    "kernel.softlockup_panic" = 1;
    "kernel.hardlockup_panic" = 1;
    # 2026-12-25: journald stalled and took input/display with it, while the kernel kept running.
    # A task stuck in D state for hung_task_timeout_secs (120 s) now panics, so pstore keeps its stack.
    "kernel.hung_task_panic" = 1;
  };
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/3f70d35f-95fa-4d3d-a870-0a476264a063";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/6030-8A58";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  fileSystems."/data" = {
    device = "/dev/disk/by-label/data";
    fsType = "ext4";
    options = [ "nofail" ];
  };

  fileSystems."/games" = {
    device = "/dev/disk/by-label/games";
    fsType = "ext4";
    options = [ "noatime" "nofail" ];
  };

  services.fstrim.enable = true;
  services.smartd.enable = true;

  # Before suspend, the kernel only sends STANDBY IMMEDIATE to disks that report
  # "active"; the 16 TB Seagate often reports an EPC idle state instead, so S3 cut
  # its power with the heads loaded (emergency retracts, SMART 192 = 8 of 14
  # power cycles on 2026-12-08). Park and spin down spinning SATA disks ourselves.
  powerManagement.powerDownCommands = ''
    sync
    for dev in /sys/block/sd*; do
      [ "$(cat "$dev/queue/rotational")" = 1 ] || continue
      case "$(readlink -f "$dev")" in */ata[0-9]*/*) ;; *) continue ;; esac
      ${pkgs.hdparm}/bin/hdparm -y "/dev/$(basename "$dev")" || true
    done
  ''
  # That controller fails to restore its state on every S3 resume ("xHC error in resume,
  # USBSTS 0x401, Reinit"), so the AX200 Bluetooth has to reload its firmware in the
  # middle of a messy reinit. On 2026-12-12 the upload timed out and left the chip dead
  # until the next power cycle. Detach the controller before sleep and probe it fresh
  # after resume, like at boot. (USB wake on this bus was already disabled.)
  + forChipsetXhci ''
    if [ -e "$dev/driver" ]; then echo "$(basename "$dev")" > "$dev/driver/unbind" || true; fi
  '';
  powerManagement.resumeCommands = forChipsetXhci ''
    if [ ! -e "$dev/driver" ]; then echo "$(basename "$dev")" > /sys/bus/pci/drivers/xhci_hcd/bind || true; fi
  '';

  # swapfile on the NVMe (/games) instead of lvm-swap on the BX500 SATA SSD (since 2026-12-23).
  # nofail: like /games itself, don't hold up boot if the NVMe is missing.
  swapDevices = [
    {
      device = "/games/swapfile";
      size = 32 * 1024; # MiB
      options = [ "defaults" "nofail" ];
    }
  ];

  security.tpm2.enable = false;

}
