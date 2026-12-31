{
  inputs,
  lib,
  pkgs,
  flake,
  ...
}:
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
  ];

  home-manager = {
    useUserPackages = true;
    sharedModules = [
      {
        programs.chromium.package = lib.mkDefault (pkgs.chromium.override { enableWideVine = true; });
      }
    ];
    extraSpecialArgs = {
      inherit flake inputs;
    };
  };
}
