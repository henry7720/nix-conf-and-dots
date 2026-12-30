{ pkgs, ... }:

{
  home.packages = [
    # Run a package temporarily: nr cowsay hi
    (pkgs.writeShellApplication {
      name = "nr";
      text = ''
        if (($# == 0)); then
          echo "usage: nr <pkg> [args...]" >&2
          exit 1
        fi
        pkg="$1"
        shift
        exec nix run "nixpkgs#$pkg" -- "$@"
      '';
    })

    # Open a shell with packages: ns ripgrep jq
    (pkgs.writeShellApplication {
      name = "ns";
      text = ''
        if (($# == 0)); then
          echo "usage: ns <pkg>..." >&2
          exit 1
        fi
        exec nix shell "''${@/#/nixpkgs#}"
      '';
    })
  ];
}
