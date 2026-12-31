# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../shared-modules/common.nix
    ../../shared-modules/servers/common.nix
    ../../shared-modules/servers/laptop.nix
    ../../shared-modules/servers/k3s/common.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 20;
      };

      efi = {
        canTouchEfiVariables = true;
      };
    };

    # needed to prevent consolefont from getting unset on boot
    initrd.kernelModules = [ "i915" ];
  };

  # Enable networking
  networking = {
    hostName = "k8s-host1"; # Define your hostname.

    networkmanager = {
      enable = true;
      wifi.powersave = false;
    };
  };

  services.k3s = {
    serverAddr = "https://192.168.1.254:6443"; # use serverAddr
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."host1" = {
    isNormalUser = true;
    description = "Chromebook";
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    # packages = with pkgs; [];
  };

  # DON'T CHANGE; READ DOCS: https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.11";
}
