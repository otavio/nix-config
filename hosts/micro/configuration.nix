{
  inputs,
  lib,
  pkgs,
  flake,
  ...
}:

{
  imports =
    with inputs.nixos-hardware.nixosModules;
    [
      common-cpu-amd-pstate
      common-gpu-amd-sea-islands
      common-pc-ssd
    ]
    ++ [
      ../features/required

      ../features/optional/bluetooth.nix
      ../features/optional/desktop-i3.nix
      ../features/optional/docker.nix
      ../features/optional/latest-linux-kernel.nix
      ../features/optional/msmtp.nix
      ../features/optional/network-manager.nix
      ../features/optional/nix-ld.nix
      ../features/optional/no-mitigations.nix
      ../features/optional/pipewire.nix
      ../features/optional/quietboot.nix
      ../features/optional/tailscale.nix
      ../features/optional/voice-coding.nix
      ../features/optional/zram-swap.nix

      ../../users/otavio/system

      flake.nixosModules.disk-cleanup
      flake.nixosModules.restic-r2

      ./chromium.nix
      ./split-dns.nix
      ./openweathermap.nix
      ./partitioning.nix
      ./shellhub-agent.nix
      ./whisrs.nix
      ./wireguard.nix
    ];
  networking.enableIPv6 = false;

  my = {
    backup = {
      user = "otavio";
      extraExcludes = [
        "--exclude='.direnv'"
        "--exclude='target'"
        "--exclude='build*/**/tmp'"
        "--exclude='node_modules'"
        "--exclude='/home/otavio/.cache'"
        "--exclude='/home/otavio/.local/share/docker'"
        "--exclude='/home/otavio/Downloads/yocto-downloads'"
        "--exclude='/home/otavio/Downloads/sstate-cache'"
        "--exclude='/home/otavio/src/oe/**/downloads'"
        "--exclude='/home/otavio/src/oe/**/sstate-cache'"
        "--exclude='/home/otavio/VMs'"
      ];
    };
    deployment.allowLocalDeployment = true;
    diskCleanup = {
      enable = true;
      user = "otavio";
      yoctoPaths = [ "src/oe" ];
    };
  };
  home-manager.users.otavio = import ../../users/otavio/home/micro.nix;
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
    kernelModules = [ "kvm-amd" ];
  };
  services = {
    udev.extraRules = ''
      # Set scheduler for NVMe
      ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/scheduler}="none"
      # Set scheduler for SSD and eMMC
      ACTION=="add|change", KERNEL=="sd[a-z]|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
      # Set scheduler for rotating disks
      ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"

      # Keystone 3 Pro
      ATTRS{idVendor}=="1209", ATTRS{idProduct}=="3001", MODE:="0666", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
    '';
    greetd = {
      enable = true;
      settings = {
        initial_session = {
          command = "${pkgs.zsh}/bin/zsh -lc startx";
          user = "otavio";
        };
        default_session = {
          # Wrap in a zsh login shell so /etc/profile and the user's zprofile
          # are sourced — without that, the X session inherits only greetd's
          # bare PAM-session PATH and i3 can't find alacritty /
          # i3-sensible-terminal / fzf (all in
          # /etc/profiles/per-user/$USER/bin).
          command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd '${pkgs.zsh}/bin/zsh -lc startx'";
          user = "greeter";
        };
      };
    };
  };
  nix.settings = {
    min-free = 100 * 1024 * 1024 * 1024;
    max-free = 300 * 1024 * 1024 * 1024;
  };
  networking = {
    domain = "casa.salvador";
    firewall.trustedInterfaces = [ "virbr0" ];
  };
  security = {
    pam.services.i3lock = {
      enable = true;
      rules.auth.unix.settings.try_first_pass = lib.mkForce false;
    };
    polkit.enable = true;
  };
  virtualisation = {
    libvirtd.enable = true;
    # VM-only overrides for `nixos-rebuild build-vm --flake .#micro`. The real
    # boot sees neither these settings nor the sops secret stub.
    vmVariant = {
      services = {
        btrfs.autoScrub.enable = lib.mkForce false;
        restic.backups = lib.mkForce { };
        getty.autologinUser = lib.mkForce "otavio";
        openssh = {
          enable = true;
          settings = {
            PasswordAuthentication = true;
            PermitRootLogin = "no";
          };
        };
      };
      networking.wireguard.interfaces = lib.mkForce { };
      programs.msmtp.accounts = lib.mkForce { };
      sops.secrets = lib.mkForce { };
      systemd.tmpfiles.rules = [
        "f /run/secrets/openai_api_key 0400 otavio users - sk-vm-dummy"
      ];
      users.users.otavio.password = lib.mkForce "vm";
      virtualisation.forwardPorts = [
        {
          from = "host";
          host.port = 2222;
          guest.port = 22;
        }
      ];
    };
  };
  environment.systemPackages = with pkgs; [
    virt-manager
    virt-viewer
  ];
}
