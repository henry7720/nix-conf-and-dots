{ pkgs, ... }:

{
  # Henry-only and Niri-specific packages without HM/NixOS modules.
  # Shared apps and Plasma-provided KDE apps live in configuration.nix.
  home.packages = with pkgs; [
    swaybg
    xwayland-satellite
    makemkv
    freefilesync
    filezilla
    remmina
    qbittorrent
    signal-desktop
    kdePackages.isoimagewriter
  ];
}
