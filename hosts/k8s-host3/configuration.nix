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
  };

  # Enable networking
  networking = {
    hostName = "k8s-host3"; # Define your hostname.

    networkmanager = {
      enable = true;
      wifi.powersave = false;
    };
  };

  services.k3s = {
    clusterInit = true; # 1st server initializes embedded etcd HA; other servers use serverAddr
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."host3" = {
    isNormalUser = true;
    description = "ASUS";
    extraGroups = [
      "wheel"
      # FOR ETHERNET REMOVE THE NETWORKMANAGER GROUP
      "networkmanager"
    ];
    # packages = with pkgs; [];
  };

  console = {
    font = "spleen-32x64";
    earlySetup = false;
  };

  # FOR ETHERNET BELOW:
  #   # Enable networking
  # networking = {
  #   hostName = "k8s-host3"; # Define your hostname.

  #   useNetworkd = true;
  #   useDHCP = true;
  # };

  # # allows first connection to bite
  # systemd.network.wait-online.anyInterface = true;
  # FOR ETHERNET ABOVE

  # DON'T CHANGE; READ DOCS: https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.11";
}
