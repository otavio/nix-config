{
  imports = [
    ../git
    ../home-manager
    ../nix
    ../ssh
  ];

  systemd.user.startServices = "sd-switch";
}
