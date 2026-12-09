# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  # Use the systemd-boot EFI boot loader, but override with lanzaboote.
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 20;
      };

      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
    };

    # Use latest kernel
    # kernelPackages = pkgs.linuxPackages_latest;

    # keep LTS fallback if i ever want both
    # specialisation.lts-kernel.configuration.boot.kernelPackages = lib.mkForce pkgs.linuxPackages;

    #default old version
    kernelPackages = pkgs.linuxPackages;

    # zram swap recommendations arch wiki
    kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
      "vm.page-cluster" = 0;
    };
  };

  console = {
    packages = with pkgs; [ spleen ];
    font = "spleen-12x24";
    earlySetup = true;
  };

  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  nix = {
    channel.enable = false; # optional
    registry.nixpkgs.flake = inputs.nixpkgs;

    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };

  };

  # Enable networking
  networking = {
    hostName = "k8s-host1"; # Define your hostname.

    networkmanager = {
      enable = true;
      # better backend than wpa_supplicant
      #wifi.backend = "iwd";
    };

    # explicitly enable firewall, even though it's default
    firewall = {
      enable = true;
      allowedTCPPorts = [ 6443 ]; # apiserver
      extraCommands = ''
        iptables -A nixos-fw -s 10.42.0.0/16 -j ACCEPT # pods
        iptables -A nixos-fw -s 10.43.0.0/16 -j ACCEPT # services
      '';
    };
  };

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocales = [
      "zh_TW.UTF-8/UTF-8"
      "zh_CN.UTF-8/UTF-8"
    ];

    # not necessary, but use to override if ever desired
    # extraLocaleSettings = {
    #   LC_ADDRESS = "en_US.UTF-8";
    #   LC_IDENTIFICATION = "en_US.UTF-8";
    #   LC_MEASUREMENT = "en_US.UTF-8";
    #   LC_MONETARY = "en_US.UTF-8";
    #   LC_NAME = "en_US.UTF-8";
    #   LC_NUMERIC = "en_US.UTF-8";
    #   LC_PAPER = "en_US.UTF-8";
    #   LC_TELEPHONE = "en_US.UTF-8";
    #   LC_TIME = "en_US.UTF-8";
    # };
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

  programs = {
    # external binary compatibility
    nix-ld.enable = true;
  };

  # virtualisation = {
  #   podman = {
  #     enable = true;
  #     dockerCompat = true;
  #   };
  # };

  # setup zram, defaults 50% memory and zstd are good
  zramSwap.enable = true;

  services = {
    # good for SSDs
    fstrim.enable = true;

    # Enable fwupd
    fwupd.enable = true;

    tailscale.enable = true;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # environment = {
  #   systemPackages = with pkgs; [
  #     packages go here
  #   ];
  # };
  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  # environment = {
  #   systemPackages = with pkgs; [
  #   vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
  #   wget
  #    brightnessctl
  #    playerctl
  #    swaylock
  #    ntfs3g
  #  ];
  #};

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11"; # Did you read the comment?

}
