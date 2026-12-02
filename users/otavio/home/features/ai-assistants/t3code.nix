{ lib, pkgs, ... }:

{
  # T3 Code puts its own codex first on PATH, so give it the bash wrapper.
  # t3code-nix wraps the nixpkgs package, which takes the codex argument.
  home.packages = [
    (pkgs.t3code.override (old: {
      t3code = old.t3code.override { codex = import ./codex-bash.nix { inherit lib pkgs; }; };
    }))
  ];
}
