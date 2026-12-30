{ ... }:

{
  imports = [
    #   ./user-modules/packages.nix
    #   ./user-modules/theming.nix
    #   ./user-modules/desktop.nix
    ../../shared-modules/servers/packages.nix
    ../../shared-modules/packages.nix
    ../../shared-modules/programs.nix
  ];

  home = {
    username = "host3";
    homeDirectory = "/home/host3";
    stateVersion = "26.11";

    # sessionPath = [
    #   "$HOME/.local/bin"
    #   "$HOME/bin"
    # ];

    # sessionVariables = {
    #   _JAVA_AWT_WM_NONREPARENTING = "1";
    #   PODMAN_COMPOSE_WARNING_LOGS = "false";
    # };
  };

  programs.home-manager.enable = true;
}
