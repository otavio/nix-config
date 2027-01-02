{
  config,
  lib,
  pkgs,
  flake,
  ...
}:

let
  credentialGuard = import ./credential-guard.nix { inherit pkgs; };

  configDir = "${config.xdg.configHome}/opencode";

  # opencode has no environment policy of its own, so the guard has to travel
  # with the binary: the vars must already be set when it spawns a command.
  opencodePackage = pkgs.symlinkJoin {
    name = "opencode-${pkgs.opencode.version}";
    paths = [ pkgs.opencode ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/opencode \
        ${lib.concatStringsSep " \\\n        " (
          lib.mapAttrsToList (name: value: "--set ${name} ${lib.escapeShellArg value}") (
            credentialGuard.mkAgentEnv "opencode"
          )
        )}
    '';
  };

  # Names USER.md alone, not the concatenated document the other agents get:
  # that one includes the RTK awareness text, which opencode does not need.
  settings = {
    "$schema" = "https://opencode.ai/config.json";
    instructions = [ "${configDir}/USER.md" ];

    # An "ask" here was never resolved under T3 Code, so runs stalled for hours
    # on the first read of a dependency or scratch path.
    permission.external_directory = {
      "*" = "ask";
      "/tmp/*" = "allow";
      "/nix/store/*" = "allow";
      "${config.home.homeDirectory}/go/pkg/mod/*" = "allow";
      "${config.home.homeDirectory}/.cargo/registry/*" = "allow";
    };
  };
in
{
  home.packages = [ opencodePackage ];

  xdg.configFile = {
    "opencode/opencode.json".source = (pkgs.formats.json { }).generate "opencode.json" settings;

    "opencode/USER.md".source = ./USER.md;
    "opencode/docs".source = "${flake}/docs/ai";

    # RTK reaches opencode as a plugin, not as an awareness document; the
    # plugin directory is loaded at startup.
    "opencode/plugins/rtk.ts".source = "${pkgs.rtk.src}/hooks/opencode/rtk.ts";
  };
}
