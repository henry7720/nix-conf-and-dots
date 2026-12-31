{ ... }:

{
  imports = [
    ../../shared-modules/servers/packages.nix
    ../../shared-modules/packages.nix
    ../../shared-modules/programs.nix
  ];

  home = {
    username = "host1";
    homeDirectory = "/home/host1";
    stateVersion = "26.11"; # DON'T CHANGE; READ DOCS
  };

  programs.home-manager.enable = true;
}
