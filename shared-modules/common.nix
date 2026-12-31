{
  pkgs,
  inputs,
  lib,
  ...
}:

{
  # zram swap recommendations arch wiki
  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.page-cluster" = 0;
  };

  console = {
    packages = with pkgs; [ spleen ];
    font = lib.mkDefault "spleen-12x24";
    earlySetup = lib.mkDefault true;
  };

  nix = {
    channel.enable = false;
    registry.nixpkgs.flake = lib.mkDefault inputs.nixpkgs;

    settings = {
      allowed-users = [ "@wheel" ];
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 21d";
    };
  };

  time.timeZone = "America/New_York";

  i18n = {
    defaultLocale = "en_US.UTF-8";
  };

  # setup zram, defaults 50% memory and zstd are good
  zramSwap.enable = true;

  systemd.oomd.enable = true;

  # explicitly enable despite being default
  networking.firewall.enable = true;

  services.tailscale.enable = true;

  nixpkgs.config.allowUnfree = true;
}
