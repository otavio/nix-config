{ inputs, flake, ... }:

{
  imports =
    with inputs.nixos-hardware.nixosModules;
    [
      common-cpu-intel
      common-gpu-intel
      common-pc-laptop-ssd
    ]
    ++ [
      ../features/required

      ../features/optional/auto-upgrade.nix
      ../features/optional/bluetooth.nix
      ../features/optional/desktop-cinnamon.nix
      ../features/optional/epson-l495.nix
      ../features/optional/latest-linux-kernel.nix
      ../features/optional/msmtp.nix
      ../features/optional/mute-on-lock.nix
      ../features/optional/network-manager.nix
      ../features/optional/no-mitigations.nix
      ../features/optional/pipewire.nix
      ../features/optional/pt-br-locale.nix
      ../features/optional/quietboot.nix
      ../features/optional/zram-swap.nix

      ../../users/bruna/system
      ../../users/otavio/system

      flake.nixosModules.restic-r2
      inputs.zoomies.nixosModules.zoomies

      ./partitioning.nix
    ];
  my = {
    backup = {
      user = "bruna";
      prune = true;
    };
    deployment = {
      targetHost = "10.4.0.51";
      buildOnTarget = true;
    };
  };
  services.logind.settings.Login = {
    IdleAction = "hibernate";
    IdleActionSec = "30min";
  };
  users.users.kadu.uid = 1003;
  zoomies = {
    enable = true;
    desktopSessions.bruna = {
      avatar = "🌻";
      color = "yellow";
      name = "Bruna";
      session = "cinnamon";
    };
    kids.kadu = {
      avatar = "🦖";
      color = "green";
      name = "Kadu";
    };
    older.enable = false;
  };
  home-manager.users = {
    bruna = import ../../users/bruna/home;
    otavio = import ../../users/otavio/home/features/global;
  };
  boot = {
    loader.systemd-boot.enable = true;
    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "usbhid"
      ];
      kernelModules = [ ];
    };
    kernelModules = [ "kvm-intel" ];
    resumeDevice = "/dev/disk/by-partlabel/root";
    # From `btrfs inspect-internal map-swapfile -r /.swapvol/swapfile`;
    # recreating the swapfile changes it.
    kernelParams = [ "resume_offset=20227328" ];
  };
}
