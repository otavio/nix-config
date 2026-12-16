{
  config,
  lib,
  pkgs,
  ...
}:

{
  nixpkgs = {
    config = {
      allowUnfree = true;
    };
  };

  home = {
    username = lib.mkDefault "bruna";
    homeDirectory = lib.mkDefault "/home/${config.home.username}";
    stateVersion = lib.mkDefault "26.11";
  };

  programs.chromium.enable = true;
  services.flameshot.enable = true;

  home.packages = with pkgs; [
    libreoffice
    system-config-printer
    simple-scan
  ];
}
