{
  config,
  osConfig ? null,
  ...
}:

let
  hostName = osConfig.networking.hostName or config.networking.hostName;
in
{
  programs = {
    bash = {
      enable = true;

      shellAliases = {
        vi = "hx";
        vim = "hx";

        # low-risk changes only
        up-live = "nixos-rebuild switch --flake ~/nixos#${hostName} --sudo";

        # Update flakes for actual updates
        # Test build to see if it builds!
        up-flake = "(cd ~/nixos && nix flake update && nixos-rebuild boot --flake .#${hostName} --sudo)";

        # Higher risk changes: install as the next boot entry without touching the running system
        # if it doesn't boot you lose nothing
        up-boot = "nixos-rebuild boot --flake ~/nixos#${hostName} --sudo";

        # Firmware (BIOS/EC) updates, which don't come from nixpkgs
        up-fw = "fwupdmgr refresh && fwupdmgr update";
      };

      initExtra = ''export PS1="\[\e]0;\u@\h: \w\a\]\[\033[01;35m\]\u@\h\[\033[00m\]:\[\033[01;36m\]\w\[\033[00m\]\$ "'';
    };

    helix = {
      enable = true;
      defaultEditor = true;
    };

    gh = {
      enable = true;
      gitCredentialHelper = {
        enable = true;
        hosts = [
          "https://github.com"
          "https://gist.github.com"
        ];
      };
    };

    git = {
      enable = true;
      settings = {
        user = {
          name = "Henry Trowbridge";
          email = "henry@htrow.dev";
        };
        init.defaultBranch = "main";
        push.autoSetupRemote = true;
      };
    };

    # enable bash integration
    direnv = {
      enable = true;
      enableBashIntegration = true;
      nix-direnv.enable = true;
    };

    btop.enable = true;
  };
}
