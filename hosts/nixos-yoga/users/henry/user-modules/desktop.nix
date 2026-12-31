{
  config,
  lib,
  pkgs,
  osConfig ? null,
  ...
}:

let
  homeDir = config.home.homeDirectory;
  hostName = osConfig.networking.hostName or config.networking.hostName;
  fullDotfilesDir = "${homeDir}/nixos/hosts/${hostName}/users/${config.home.username}/dotfiles";
  symlink = config.lib.file.mkOutOfStoreSymlink;
  niriPkg = osConfig.programs.niri.package or pkgs.niri;
  acPower = "${pkgs.systemd}/bin/systemd-ac-power";
  niriOnly = "XDG_CURRENT_DESKTOP=niri";
  lockCmd = "${
    pkgs.writeShellApplication {
      name = "niri-lock";
      runtimeInputs = [
        pkgs.procps
        config.programs.swaylock.package
      ];
      text = ''
        pgrep -U "$UID" -x swaylock >/dev/null || swaylock -f --scaling fill -i "${../dotfiles/niri/Chicago.jpg}"
      '';
    }
  }/bin/niri-lock";
in
{
  services = {
    # prompt for passwords graphically
    hyprpolkitagent.enable = true;

    mako = {
      enable = true;
      settings = {
        background-color = "#11111bef";
        border-color = "#7e57c2ff";
        default-timeout = 10000;
      };
    };

    wl-clip-persist = {
      enable = true;
      clipboardType = "regular"; # Avoids primary-selection quirks in Firefox/editors
    };

    swayidle = {
      enable = true;
      events = {
        before-sleep = lockCmd;
        lock = lockCmd;
      };
      timeouts = [
        {
          timeout = 600; # 10 min: lock screen on battery only
          command = "${acPower} || ${lockCmd}";
        }
        {
          timeout = 900; # 15 min: turn off monitors
          command = "${niriPkg}/bin/niri msg action power-off-monitors";
          resumeCommand = "${niriPkg}/bin/niri msg action power-on-monitors";
        }
        {
          timeout = 1200; # 20 min: suspend on battery only
          command = "${acPower} || ${pkgs.systemd}/bin/systemctl suspend";
        }
      ];
    };
  };

  systemd.user.services = {
    hyprpolkitagent.Unit.ConditionEnvironment = niriOnly;
    wl-clip-persist.Unit.ConditionEnvironment = niriOnly;
    # mkForce overrides HM's single-string WAYLAND_DISPLAY default; keep both so
    # swayidle neither starts outside Niri nor fails without a Wayland socket
    swayidle.Unit.ConditionEnvironment = lib.mkForce [
      "WAYLAND_DISPLAY"
      niriOnly
    ];

    niri-float-bitwarden = {
      Unit = {
        Description = "Float and center Firefox Bitwarden extension popups in Niri";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
        ConditionEnvironment = niriOnly;
      };
      Service = {
        ExecStart = "${
          pkgs.writeShellApplication {
            name = "niri-float-bitwarden";
            runtimeInputs = [
              niriPkg
              pkgs.jq
            ];
            text = ''
              w=450
              h=500
              bar_height=20

              declare -A seen=()

              niri msg -j event-stream | jq --unbuffered -r '
                if has("WindowClosed") then
                  "close \(.WindowClosed.id)"
                else
                  ((.WindowOpenedOrChanged.window // empty), (.WindowsChanged.windows[]? // empty))
                  | select(
                      .is_floating == false
                      and (.app_id // "" | test("^(firefox|org\\.mozilla\\.firefox)$"))
                      and (.title // "" | test("^Extension: \\(Bitwarden Password Manager\\)"))
                    )
                  | "float \(.id)"
                end
              ' | while read -r action id; do
                case "$action" in
                  float)
                    [[ -n "''${seen[$id]+x}" ]] && continue
                    seen[$id]=1
                    niri msg action move-window-to-floating --id "$id" >/dev/null 2>&1 || true
                    niri msg action set-window-width --id "$id" "$w" >/dev/null 2>&1 || true
                    niri msg action set-window-height --id "$id" "$h" >/dev/null 2>&1 || true
                    if read -r ow oh < <(niri msg --json focused-output | jq -r '.logical | "\(.width) \(.height)"' || true) && [[ -n "''${ow:-}" && -n "''${oh:-}" ]]; then
                      niri msg action move-floating-window --id "$id" -x "$(( (ow - w) / 2 ))" -y "$(( (oh - bar_height - h) / 2 ))" >/dev/null 2>&1 || true
                    fi
                    ;;
                  close)
                    unset 'seen[$id]'
                    ;;
                esac
              done
            '';
          }
        }/bin/niri-float-bitwarden";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };

  programs = {
    waybar = {
      enable = true;
      #systemd.enable = true;
    };

    fuzzel = {
      enable = true;
      settings = {
        main = {
          icon-theme = "Papirus-Dark";
          width = 40;
          # tabs = 8;
          horizontal-pad = 8;
          vertical-pad = 2;
        };

        colors = {
          background = "11111bdf";
          text = "fcfcfcff";
          prompt = "fcfcfcff";
          input = "fcfcfcff";
          selection = "3daee9ff";
          selection-text = "fcfcfcff";
          border = "7e57c2ff";
        };

        border = {
          width = 2;
          radius = 0;
        };
      };
    };
  };

  xfconf.settings = {
    thunar = {
      "last-view" = "ThunarDetailsView";
      "last-show-hidden" = true;
      "misc-single-click" = false;
      "misc-use-csd" = false;
      "misc-text-beside-icons" = false;
      "misc-symbolic-icons-in-sidepane" = false;
      "misc-date-style" = "THUNAR_DATE_STYLE_LONG";
      "misc-full-path-in-tab-title" = false;
      "misc-confirm-move-to-trash" = true;
      "misc-window-title-style" = "THUNAR_WINDOW_TITLE_STYLE_FULL_PATH_WITH_THUNAR_SUFFIX";
      "hidden-bookmarks" = [ "network:///" ];
    };
    thunar-volman = {
      "automount-drives/enabled" = true;
    };
  };

  xdg.mimeApps =
    let
      browser = "firefox.desktop";
      editor = "org.kde.kwrite.desktop";
    in
    {
      enable = true;
      defaultApplications = {
        "x-scheme-handler/http" = browser;
        "x-scheme-handler/https" = browser;
        "x-scheme-handler/chrome" = browser;
        "text/html" = browser;
        "application/x-extension-htm" = browser;
        "application/x-extension-html" = browser;
        "application/x-extension-shtml" = browser;
        "application/xhtml+xml" = browser;
        "application/x-extension-xhtml" = browser;
        "application/x-extension-xht" = browser;
        "application/pdf" = "org.kde.okular.desktop";
        "inode/directory" = "thunar.desktop";
        "x-scheme-handler/terminal" = "kitty.desktop";

        "text/plain" = editor;
        "inode/x-empty" = editor;
        "text/css" = editor;
        "text/x-nix" = editor;
        "application/xml" = editor;
        "text/markdown" = editor;
        "video/mp4" = "vlc.desktop";
        "video/webm" = "vlc.desktop";
        "audio/mp4" = "audacious.desktop";
      };
    };

  home.file = {
    "Documents/Personal/FAMILY MEDIA ARCHIVE".source =
      symlink "/run/media/henry/Diff_Backups/FAMILY MEDIA ARCHIVE";
  };

  xdg.configFile = {
    "waybar".source = symlink "${fullDotfilesDir}/waybar";
    "Thunar/uca.xml".source = ../dotfiles/Thunar/uca.xml;
    "xdg-terminals.list".text = "kitty.desktop";
    "niri".source = symlink "${fullDotfilesDir}/niri";
    "arch-dev".source = symlink "${fullDotfilesDir}/arch-dev";
    "fcitx5".source = symlink "${fullDotfilesDir}/fcitx5";
    "pika-backup".source = symlink "${fullDotfilesDir}/pika-backup";
    "systemd/user/mako.service.d/niri-only.conf".text = ''
      [Unit]
      ConditionEnvironment=${niriOnly}
    '';
  };
}
