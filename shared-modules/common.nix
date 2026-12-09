{
  pkgs,
  inputs,
  ...
}:

{
  boot = {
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

  nix = {
    channel.enable = false;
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

  time.timeZone = "America/New_York";

  i18n = {
    defaultLocale = "en_US.UTF-8";
  };

  programs.nix-ld.enable = true;

  # setup zram, defaults 50% memory and zstd are good
  zramSwap.enable = true;

  services = {
    tailscale.enable = true;
  };

  systemd.services = {
    oomd.enable = true;

    # annoying wait
    NetworkManager-wait-online.enable = lib.mkForce false;
  };

  nixpkgs.config.allowUnfree = true;
}
