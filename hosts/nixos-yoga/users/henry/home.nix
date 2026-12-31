{ ... }:

{
  imports = [
    ../../../../shared-modules/packages.nix
    ../../../../shared-modules/programs.nix
    ./user-modules/packages.nix
    ./user-modules/theming.nix
    ./user-modules/desktop.nix
    ./user-modules/programs.nix
  ];

  home = {
    username = "henry";
    homeDirectory = "/home/henry";
    stateVersion = "26.05"; # DON'T CHANGE; READ DOCS

    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/bin"
    ];

    sessionVariables = {
      _JAVA_AWT_WM_NONREPARENTING = "1";
      PODMAN_COMPOSE_WARNING_LOGS = "false";
    };
  };

  programs.home-manager.enable = true;
}
