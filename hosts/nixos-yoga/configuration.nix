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

    lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      # place this in lanzaboote
      configurationLimit = 20;
    };

    loader = {
      # force off systemd-boot for lanzaboote
      systemd-boot = {
        enable = lib.mkForce false;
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

    # LOAD GPU DRIVER for encryption prompt to external monitors
    initrd = {
      kernelModules = [ "amdgpu" ];

      # needed for fstrim set to correct luks device in future
      luks.devices."luks-41e666ac-09ec-4832-882d-24a07775230a".allowDiscards = true;
    };

    kernelModules = [
      # ensure we can set conservation mode on every boot
      "ideapad_laptop"
      # for nixos blu-ray ripping:
      "sg"
    ];

    # zram swap recommendations arch wiki
    kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
      "vm.page-cluster" = 0;
    };
  };

  # enable btrfs performance settings, especially compression
  # retroactively run: sudo btrfs filesystem defragment -r -v -czstd /home
  # works on other subvolumes but you shouldn't need it anywhere else
  fileSystems = {
    "/".options = [
      "compress=zstd:1"
      "noatime"
    ];
    "/home".options = [
      "compress=zstd:1"
      "noatime"
    ];
    "/nix".options = [
      "compress=zstd:1"
      "noatime"
    ];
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
    hostName = "nixos-yoga"; # Define your hostname.

    networkmanager = {
      enable = true;
      # better backend than wpa_supplicant
      #wifi.backend = "iwd";

      # use fedora default local DNS caching resolver
      dns = "systemd-resolved";
    };

    # explicitly enable firewall, even though it's default
    firewall.enable = true;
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

    inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        addons =
          (with pkgs.qt6Packages; [
            fcitx5-chinese-addons
            fcitx5-qt
          ])
          ++ (with pkgs; [ fcitx5-gtk ]);
      };
    };
  };

  fonts.packages = with pkgs; [
    noto-fonts
    nerd-fonts.jetbrains-mono
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    arphic-ukai
    arphic-uming
    jigmo
  ];

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."henry" = {
    isNormalUser = true;
    description = "Henry";
    extraGroups = [
      "networkmanager"
      "wheel"
      "cdrom"
      "libvirtd"
      "scanner"
      "lp"
    ];
    # packages = with pkgs; [];
  };

  programs = {
    niri = {
      enable = true;
      useNautilus = false;
    };

    thunar = {
      enable = true;
      plugins = with pkgs; [
        thunar-archive-plugin
        thunar-volman
      ];
    };

    #setup for thunar by nix docs
    xfconf = {
      enable = true;
    };

    virt-manager.enable = true;
    dconf.enable = true;
    k3b.enable = true;

    # external binary compatibility
    nix-ld.enable = true;
  };

  virtualisation = {
    libvirtd.enable = true;

    podman = {
      enable = true;
      dockerCompat = true;
    };
  };

  security.rtkit.enable = true;
  #pam.services.swaylock = {};

  hardware = {
    bluetooth = {
      enable = true;
      powerOnBoot = false;
    };

    # enable scanning support
    sane = {
      enable = true;
      extraBackends = [ pkgs.sane-airscan ];
      # disable default backend
      disabledDefaultBackends = [ "escl" ];
      # define more backends above for old scanners
    };
  };

  systemd = {
    services = {
      # Custom service to force battery to STAY NOT CHARGING PAST 80%
      battery-conservation = {
        wantedBy = [ "multi-user.target" ];
        after = [ "systemd-modules-load.service" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        # Force 80% charge limit
        script = "echo Long_Life > /sys/class/power_supply/BAT0/charge_types";
      };

      # annoying wait
      NetworkManager-wait-online.enable = lib.mkForce false;
    };

    oomd.enable = true;
  };

  # setup zram, defaults 50% memory and zstd are good
  zramSwap.enable = true;

  services = {
    tuned = {
      enable = true;
      ppdSupport = true;
    };

    # good for SSDs
    fstrim.enable = true;

    greetd = {
      enable = true;
      settings = {
        default_session = {
          # Launches tuigreet, shows the time, and sets Niri as the default command
          command = "${pkgs.tuigreet}/bin/tuigreet --time --cmd niri-session";
          user = "greeter";
        };
      };
    };

    # enable systemd-resolved, disable multicastto avoid avahi conflict
    resolved = {
      enable = true;
      settings.Resolve.MulticastDNS = false; # or "no" / "resolve"
    };

    # Enable fwupd
    fwupd.enable = true;

    # match niri's default
    gnome.gnome-keyring.enable = true;

    # for xfce
    tumbler.enable = true;

    gvfs.enable = true;

    udisks2.enable = true;

    flatpak.enable = true;

    upower.enable = true;

    tailscale.enable = true;

    ipp-usb.enable = true;
    #sudo firintd-enroll henry
    fprintd.enable = true;

    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    printing = {
      enable = true;
      startWhenNeeded = true;
      browsed.enable = false;
      # define drivers = ... here for old printers
    };

    # Configure keyboard map in X11
    xserver.xkb = {
      layout = "us";
      variant = "";
    };

    pulseaudio.enable = false;

    pipewire = {
      enable = true;
      alsa.enable = true;
      #alsa.support32Bit = true;
      pulse.enable = true;

      #if you want JACK apps, uncomment
      #jack.enable = true;
    };

    btrfs.autoScrub = {
      enable = true;
      interval = "monthly";
      fileSystems = [ "/" ];
    };
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  environment = {
    systemPackages = with pkgs; [
      brightnessctl
      sbctl
    ];
  };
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
  system.stateVersion = "26.05"; # Did you read the comment?

}
