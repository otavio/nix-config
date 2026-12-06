{ inputs }:

{
  # Auto-discover custom packages from packages/*.nix
  additions =
    final: _:
    let
      packagesDir = ../packages;
      entries = builtins.readDir packagesDir;
      nixFiles = builtins.filter (n: entries.${n} == "regular" && builtins.match ".*\\.nix" n != null) (
        builtins.attrNames entries
      );
      scope = {
        pkgs = final;
        inherit (final) lib;
      };
      callPkg =
        path:
        let
          fn = import path;
        in
        fn (builtins.intersectAttrs (builtins.functionArgs fn) scope);
    in
    builtins.listToAttrs (
      builtins.map (
        file:
        let
          name = builtins.replaceStrings [ ".nix" ] [ "" ] file;
        in
        {
          inherit name;
          value = callPkg (packagesDir + "/${file}");
        }
      ) nixFiles
    );

  t3code = inputs.t3code-nix.overlays.default;

  # Discord 1.0.171 loads local modules only when build_info.json sets
  # disableUpdater and localModulesRoot; without them it fails with "Cannot find
  # module 'discord_desktop_core'". Backport of NixOS/nixpkgs#596428; remove
  # when nixos-unstable includes it.
  discord-local-modules = final: prev: {
    discord = prev.discord.override {
      unwrappedDiscord = prev.discord.unwrappedDiscord.overrideAttrs (old: {
        postInstall = ''
          for app in $out/opt/*/; do
            ${final.lib.getExe final.jq} --arg root "''${app}modules" \
              '. + { disableUpdater: true, localModulesRoot: $root }' \
              "$app/resources/build_info.json" > build_info.json
            install -m444 build_info.json "$app/resources/build_info.json"
          done
        ''
        + (old.postInstall or "");
      });
    };
  };

  llm-agents = final: _: {
    inherit (inputs.llm-agents.packages.${final.stdenv.hostPlatform.system})
      claude-code
      codex
      herdr
      hunk
      opencode
      rtk
      ;
  };
}
