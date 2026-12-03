{
  ...
}:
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
  ];
  # turn detected lockups into panics, so efi-pstore saves the kernel log
  # (systemd-pstore archives it to /var/lib/systemd/pstore on the next boot)
  boot.kernel.sysctl = {
    "kernel.softlockup_panic" = 1;
    "kernel.hardlockup_panic" = 1;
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

  swapDevices = [
    { device = "/dev/disk/by-uuid/02403e27-122d-46e0-b507-eca920abec5e"; }
  ];

  security.tpm2.enable = false;

}
