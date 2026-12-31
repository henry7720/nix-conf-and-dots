{ pkgs, ... }:

{
  # Henry-only or HM-configured programs.
  # Shared unconfigured apps (obs-studio, libreoffice-qt, qalculate-qt, distrobox,
  # ungoogled-chromium) live in configuration.nix.
  programs = {
    kitty = {
      enable = true;
      font = {
        name = "JetBrainsMonoNL Nerd Font";
        size = 14.0;
      };

      settings = {
        bold_font = "auto";
        italic_font = "auto";
        bold_italic_font = "auto";
        disable_ligatures = "always";
        confirm_os_window_close = 0;
        remember_window_size = "no";
        background_opacity = "0.85";
        background = "#11111b";
        dynamic_background_opacity = "yes";
      };
    };

    joplin-desktop.enable = true;

    yt-dlp.enable = true;
    jq.enable = true;

    firefox = {
      enable = true;
      profiles.default = {
        isDefault = true;
        path = "lr2w8zpp.default";
        settings = {
          "browser.urlbar.trimURLs" = false;
          "browser.gesture.swipe.left" = "cmd_scrollLeft";
          "browser.gesture.swipe.right" = "cmd_scrollRight";
        };
      };
    };

    vscodium.enable = true;

    # enable bash integration
    direnv = {
      enable = true;
      enableBashIntegration = true;
      nix-direnv.enable = true;
    };

    # temp disable for failing system build
    # anki.enable = true;

    swaylock.enable = true;
    wiremix.enable = true;
    antigravity-cli.enable = true;
  };
}
