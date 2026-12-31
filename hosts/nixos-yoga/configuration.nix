# Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  config,
  pkgs,
  lib,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../shared-modules/common.nix

    # users
    ./users/henry/henry.nix
    ./users/nina.nix
    # ADD k3s TEMPORARY BELOW:
    ../../shared-modules/servers/k3s/common.nix
  ];

  # ADD FOR GETTING HOOKED INTO k3s TEMPORARY
  services.k3s = {
    # made ip reservation
    serverAddr = "https://192.168.1.254:6443"; # use serverAddr
  };

  # NO SSHing
  services.tailscale.extraSetFlags = lib.mkForce [ "--ssh=false" ];
  # ADDED SO SERVICE RESOLVES
  networking.hosts = {
    "192.168.1.254" = [ "nginx.lan" ];
  };
  # REMOVE ABOVE WHEN NEW COMPUTERS HAD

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

    # Latest kernel: linuxPackages_latest;
    # keep LTS fallback if i ever want both
    # specialisation.lts-kernel.configuration.boot.kernelPackages = lib.mkForce pkgs.linuxPackages;

    # default old version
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
  };

  # Select internationalisation properties.
  i18n = {
    extraLocales = [
      "zh_TW.UTF-8/UTF-8"
      "zh_CN.UTF-8/UTF-8"
      "es_MX.UTF-8/UTF-8"
    ];
    # not necessary, but use to override per-case if ever desired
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

    # Remove KDE PIM suite (akonadi, kmail/ktnef, kontact, merkuro)
    kde-pim.enable = false;

    # Apps with NixOS modules shared across users
    # (kclock also registers D-Bus services; obs-studio supports enableVirtualCamera)
    kclock.enable = true;
    vlc.enable = true;
    vim.enable = true;
    obs-studio.enable = true;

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
  };

  services = {
    desktopManager.plasma6.enable = true;
    displayManager.plasma-login-manager.enable = true;

    # force no sleep when exiting niri
    logind.settings.Login = {
      HandleLidSwitchExternalPower = "ignore";
    };

    # prevent fighting
    displayManager.defaultSession = lib.mkForce "plasma";

    tuned = {
      enable = true;
      ppdSupport = true;
    };

    # enable systemd-resolved, disable multicastto avoid avahi conflict
    resolved = {
      enable = true;
      settings.Resolve.MulticastDNS = false;
    };

    # match niri's default
    gnome.gnome-keyring.enable = true;

    # for thunar
    tumbler.enable = true;

    gvfs.enable = true;

    udisks2.enable = true;

    flatpak.enable = true;

    upower.enable = true;

    fstrim.enable = true;

    fwupd.enable = true;

    ipp-usb.enable = true;
    #sudo fprintd-enroll henry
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

  nixpkgs.overlays = [
    (_final: prev: {
      # Trim top-level glibcLocales so buildFHSEnv apps (antigravity-ide-fhs) reuse
      # the system locales (~6 MiB) instead of pulling the full ~222 MiB archive
      glibcLocales = prev.glibcLocales.override {
        allLocales = false;
        locales = config.i18n.supportedLocales;
      };

      # Use an overlay because plasma6.nix appends skanpage outside optionalPackages
      # (when hardware.sane.enable = true), so environment.plasma6.excludePackages
      # cannot filter it. Default skanpage has tesseractLanguages = [ ] (no OCR langs).
      kdePackages = prev.kdePackages.overrideScope (
        _kfinal: kprev: {
          skanpage = kprev.skanpage.override {
            tesseractLanguages = [
              "eng"
              "chi_sim"
              "chi_tra"
              "spa"
            ]; # or null to include all languages
          };
        }
      );
    })
  ];

  environment = {
    plasma6.excludePackages = with pkgs.kdePackages; [
      elisa
      qrca
    ];

    # List packages installed in system profile.
    # You can use https://search.nixos.org/ to find more packages (and options).
    systemPackages =
      (with pkgs; [
        brightnessctl
        # Shared apps without NixOS programs.* installers (sbctl omitted: lanzaboote uses lzbt directly)
        audacious
        pika-backup
        podman-compose
        krita
        xournalpp
        trashy
        ffmpeg-full
        nixfmt
        mkvtoolnix
        playerctl
        bluetui
        gimp
        audacity
        wl-clipboard
        libreoffice-qt
        qalculate-qt
        distrobox
        # programs.chromium only manages policies/extensions, not the browser package
        ungoogled-chromium
      ])
      # group kdePackages for cleanliness
      # (breeze, breeze.qt5, gwenview, okular, ark, kate, and skanpage are already provided by plasma6;
      # skanpage's tesseractLanguages override is applied above)
      ++ (with pkgs.kdePackages; [
        kdenlive
        kolourpaint
        kcharselect
      ]);
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # DON'T CHANGE; READ DOCS: https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.05";
}
