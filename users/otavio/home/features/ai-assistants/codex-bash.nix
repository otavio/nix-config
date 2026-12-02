# Codex has no shell option and ignores $SHELL: it runs commands in the
# passwd login shell (zsh). nss_wrapper shows it a passwd entry with bash.
{ lib, pkgs }:

let
  passwdFile = "\${XDG_RUNTIME_DIR:-/tmp}/codex-passwd";
in
pkgs.symlinkJoin {
  name = "codex-bash-${pkgs.codex.version}";
  inherit (pkgs.codex) meta version;
  paths = [ pkgs.codex ];
  nativeBuildInputs = [ pkgs.makeWrapper ];
  postBuild = ''
    wrapProgram $out/bin/codex \
      --run '${pkgs.getent}/bin/getent passwd "$(${pkgs.coreutils}/bin/id -u)" \
        | ${pkgs.gnused}/bin/sed "s#:[^:]*\$#:${lib.getExe pkgs.bashInteractive}#" \
        > "${passwdFile}.$$" && ${pkgs.coreutils}/bin/mv -f "${passwdFile}.$$" "${passwdFile}"' \
      --run 'export NSS_WRAPPER_PASSWD="${passwdFile}"' \
      --set NSS_WRAPPER_GROUP /etc/group \
      --prefix LD_PRELOAD : ${pkgs.nss_wrapper}/lib/libnss_wrapper.so
  '';
}
