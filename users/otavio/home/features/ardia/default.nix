{ inputs, pkgs, ... }:

let
  inherit (inputs.ardia.packages.${pkgs.stdenv.hostPlatform.system}) nightly;
in
{
  home.packages = [
    (nightly.overrideAttrs (old: {
      # Patched into the launcher because it recognizes CLI commands such as
      # `ardia tabs` by their first argument; a wrapper that prepends the flag
      # would open the browser instead.
      postInstall = (old.postInstall or "") + ''
        substituteInPlace $out/lib/ardia/ardia-launch \
          --replace-fail 'exec "$browser" "$@"' \
            'exec "$browser" --disable-accelerated-video-encode "$@"'
      '';
    }))
  ];
}
