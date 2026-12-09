{ pkgs, inputs, ... }:

{
  # Use latest kernel
  # kernelPackages = pkgs.linuxPackages_latest;

  # keep LTS fallback if i ever want both
  # specialisation.lts-kernel.configuration.boot.kernelPackages = lib.mkForce pkgs.linuxPackages;

  # default old version
  boot.kernelPackages = pkgs.linuxPackages;

  services.tailscale.openFirewall = true;

  nix.registry.nixpkgs.flake = inputs.nixpkgs-stable;
}
