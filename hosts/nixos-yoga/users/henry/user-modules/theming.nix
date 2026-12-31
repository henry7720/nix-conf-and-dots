{ config, pkgs, ... }:

let
  homeDir = config.home.homeDirectory;
in
{
  home.pointerCursor = {
    enable = true;
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
    gtk.enable = true;
  };

  #   fonts.fontconfig = {
  #     enable = true;
  #     defaultFonts = {
  #       sansSerif = [ "Noto Sans" "Noto Sans CJK TC" "Noto Sans CJK SC" "Jigmo" ];
  #       serif = [ "Noto Serif" "Noto Serif CJK TC" "Noto Serif CJK SC" "Jigmo" ];
  #       monospace = [ "JetBrainsMonoNL Nerd Font" "Noto Sans Mono CJK TC" "Jigmo" ];
  #     };
  #   };

  gtk = {
    enable = true;
    theme = {
      name = "Breeze-Dark";
      package = pkgs.kdePackages.breeze-gtk;
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme.override { color = "violet"; };
    };
    font = {
      name = "Noto Sans";
      size = 10;
    };
    gtk2.force = true;
    gtk3 = {
      bookmarks = [
        "file://${homeDir}/Documents"
        "file://${homeDir}/Downloads"
        "file://${homeDir}/Projects"
        "file://${homeDir}/Pictures/Screenshots"
        "file://${homeDir}/nixos"
        "file://${homeDir}/Videos"
        "file://${homeDir}/Music"
        # "file://${homeDir}/Documents/tOSU"
      ];
    };
  };

  dconf.settings."org/gnome/desktop/interface" = {
    document-font-name = "Noto Sans 10";
    monospace-font-name = "JetBrainsMonoNL Nerd Font 12";
    font-antialiasing = "grayscale";
    font-hinting = "slight";
    color-scheme = "prefer-dark";
  };

  qt = {
    enable = true;
    platformTheme.name = "kde";
  };

  programs.plasma = {
    enable = true;

    fonts = {
      general = {
        family = "Noto Sans";
        pointSize = 10;
      };
      fixedWidth = {
        family = "JetBrainsMonoNL Nerd Font";
        pointSize = 10;
      };
    };

    workspace = {
      theme = "default";
      colorScheme = "BreezeDark";
      widgetStyle = "Breeze";
      iconTheme = "Papirus-Dark";
      wallpaper = ../dotfiles/niri/Chicago.jpg;
      cursor = {
        theme = "Adwaita";
        size = 24;
      };
      windowDecorations = {
        library = "org.kde.breeze";
        theme = "Breeze";
      };
      splashScreen.theme = "None";
    };

    # plasma-manager has no built-in accentColor option; run after apply_themes (priority 1)
    # runAlways prevents apply_themes re-runs from wiping the accent color
    startup.startupScript.apply-accent-color = {
      text = ''
        plasma-apply-colorscheme --accent-color '#7e57c2' BreezeDark
      '';
      priority = 2;
      runAlways = true;
    };

    input = {
      keyboard.options = [ "caps:ctrl_modifier" ];

      touchpads = [
        {
          enable = true;
          name = "ELAN06FA:00 04F3:327E Touchpad";
          vendorId = "04f3";
          productId = "327e";
          tapToClick = true;
          tapAndDrag = false;
          rightClickMethod = "twoFingers";
          naturalScroll = true;
          scrollSpeed = 0.38;
          pointerSpeed = 0.2;
          scrollMethod = "twoFingers";
        }
      ];

    };

    shortcuts = {
      kwin = {
        "Edit Tiles" = [ ];
        "Overview" = "Meta+W";
        "Window Close" = [
          "Meta+Q"
          "Alt+F4"
        ];
      };
      plasmashell = {
        "manage activities" = [ ];
      };
    };

    hotkeys.commands.launch-kitty = {
      name = "Launch Kitty";
      key = "Meta+T";
      command = "kitty";
    };

    hotkeys.commands.launch-firefox = {
      name = "Launch Firefox";
      key = "Meta+Z";
      command = "firefox";
    };

    krunner.shortcuts.launch = "Meta+Space";

    kscreenlocker.appearance.wallpaper = ../dotfiles/niri/Chicago.jpg;

    session.sessionRestore.restoreOpenApplicationsOnLogin = "startWithEmptySession";

    configFile = {
      # Disable Plasma 6's default top-left Overview hot corner
      kwinrc.Effect-overview.BorderActivate = 9;
      # Match Niri's screenshot-path (plasma-manager's spectacle module only covers shortcuts)
      spectaclerc.ImageSave.imageSaveLocation = "file://${homeDir}/Pictures/Screenshots";
    };
  };
}
