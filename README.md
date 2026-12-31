# NixOS Configuration + Dot Files

Enclosed in this repo are my configurations for my [`NixOS`](https://nixos.org/) machines (`nixos-yoga`, `k8s-host3`, `k8s-host1`), Infrastructure-as-Code-managed via a unified Flake architecture ([`flake.nix`](flake.nix)). It combines system-level NixOS configurations, shared cross-host modules ([`shared-modules/`](shared-modules/)), and user-space Home Manager modules, with version-locking via [`flake.lock`](flake.lock). Workstation and server hosts pin separate release channels — `nixos-unstable` (+ `home-manager`) for `nixos-yoga` and `nixos-26.11` (+ `home-manager/release-26.11`) for the `k8s-*` hosts — with `inputs.nixpkgs.follows` keeping each dependency graph aligned.

UEFI Secure Boot is implemented on `nixos-yoga` with custom keys generated via `sbctl` and by replacing standard `systemd-boot` (`lib.mkForce false`) with the [`lanzaboote`](https://github.com/nix-community/lanzaboote) module for signed UKI/boot generation management (while server hosts like `k8s-host1` and `k8s-host3` use standard `systemd-boot`). [`plasma-manager`](https://github.com/nix-community/plasma-manager) manages declarative Plasma 6 settings for `henry` (following `nixpkgs` and `home-manager`), and [`nix-flatpak`](https://github.com/gmodena/nix-flatpak) is stubbed out (currently commented out) in [`flake.nix`](flake.nix) for optional declarative Flatpak management.

One feature I have loved is that the Nix language has an elegance in that it has a capability of being self-documenting in some instances. While the syntax and features of the language are specialized, the language has grown on me and it will on you also.

It has been an amazing learning experience diving into the declarative world, having used both Arch and [`fedora-bootc`-enabled systems](https://github.com/henry7720/fedora-atomic-container-setup) with custom `Containerfile`-based builds/managed servers, along with others such as Debian and FreeBSD in desktop and server forms.


## Multi-Host & Shared Module Layout

Configurations are split between reusable modules under [`shared-modules/`](shared-modules/) and per-device definitions under [`hosts/`](hosts/):

* **[`shared-modules/common.nix`](shared-modules/common.nix):** Baseline system configuration shared by all hosts — zram swap and `vm.*` sysctl tuning, early `spleen-12x24` console setup, Nix flake settings (`allowed-users = [ "@wheel" ]`, `auto-optimise-store`, `channel.enable = false`, weekly GC `--delete-older-than 21d`, pinned `nixpkgs` registry), `America/New_York` timezone, `en_US.UTF-8` locale, `nix-ld`, `systemd-oomd`, `tailscale`, and `allowUnfree`.

* **[`shared-modules/packages.nix`](shared-modules/packages.nix):** Shared Home Manager helper scripts — `nr` (temporary `nix run nixpkgs#<pkg>`) and `ns` (temporary `nix shell nixpkgs#<pkg>...`).

* **[`shared-modules/programs.nix`](shared-modules/programs.nix):** Shared Home Manager CLI setup — `bash` (with custom prompt, `vi`/`vim` aliased to `hx`, and `osConfig.networking.hostName`-aware rebuild aliases), `helix` (default editor), `git`, `gh` credential helper, and `btop`.

* **[`shared-modules/servers/`](shared-modules/servers/):** Server-only shared modules:
  * **[`servers/common.nix`](shared-modules/servers/common.nix):** Sets `boot.kernelPackages = pkgs.linuxPackages`, opens the Tailscale UDP port (`openFirewall = true`), and pins `nix.registry.nixpkgs.flake` to `inputs.nixpkgs-stable`.
  * **[`servers/laptop.nix`](shared-modules/servers/laptop.nix):** Headless-laptop overrides ignoring lid switch events and disabling `sleep`, `suspend`, `hibernate`, and `hybrid-sleep` systemd targets.
  * **[`servers/packages.nix`](shared-modules/servers/packages.nix):** Shared Home Manager server packages (`curl`).
  * **[`servers/k3s/common.nix`](shared-modules/servers/k3s/common.nix):** Shared K3s HA server settings (`services.k3s` with `role = "server"`, `gracefulNodeShutdown.enable = true`, and `tokenFile = "/etc/rancher/k3s/token"`), Tailscale SSH (`extraSetFlags = [ "--ssh" ]`), and NixOS firewall rules (HTTP/HTTPS `80`/`443`, API `6443`, etcd `2379`–`2380`, kubelet `10250`, Flannel VXLAN/WireGuard UDP ports `8472`/`51820`–`51821`, trusted `cni0`/`flannel.1` interfaces, and pod/service CIDRs `10.42.0.0/16` & `10.43.0.0/16`).
  * **[`servers/kubernetes-deployments/nginx.yaml`](shared-modules/servers/kubernetes-deployments/nginx.yaml):** Example Kubernetes deployment manifest.

* **[`hosts/nixos-yoga/`](hosts/nixos-yoga/):** Primary multiuser workstation/laptop (`configuration.nix`, `hardware-configuration.nix`, and per-user configs under `users/`):
  * **[`users/henry/`](hosts/nixos-yoga/users/henry/):** Declarative admin account — `henry.nix` (NixOS user definition), `home.nix` (Home Manager entrypoint), `user-modules/` (`desktop.nix`, `theming.nix`, `programs.nix`, `packages.nix`), and `dotfiles/`.
  * **[`users/nina.nix`](hosts/nixos-yoga/users/nina.nix):** Intentionally non-declarative secondary user — no Home Manager or locked dotfiles, unprivileged (no `wheel` or `libvirtd`), with a self-contained `users.users.nina.packages` set (desktop apps, compilers/toolchains, AI coding tools, and `pika-backup`).

* **[`hosts/k8s-host1/`](hosts/k8s-host1/):** Additional K3s HA server (`configuration.nix` with `serverAddr`, `systemd-boot` `configurationLimit = 20`, `i915` in `initrd`, and `home.nix` importing the shared CLI and server packages).

* **[`hosts/k8s-host3/`](hosts/k8s-host3/):** First K3s HA bootstrap server (`configuration.nix` with `clusterInit = true`, `systemd-boot` `configurationLimit = 20`, `spleen-32x64` console font, and `home.nix` importing the shared CLI and server packages).


## System Architecture (`nixos-yoga`)

As a principle, each host's `configuration.nix` (such as [`hosts/nixos-yoga/configuration.nix`](hosts/nixos-yoga/configuration.nix)) is focused on software interacting with hardware, kernel interfaces, and components requiring root privileges (system daemons, boot, storage, and virtualization), alongside a per-device [`hardware-configuration.nix`](hosts/nixos-yoga/hardware-configuration.nix) generated via `nixos-generate-config`. (`nixos-yoga` also temporarily imports `shared-modules/servers/k3s/common.nix` with Tailscale SSH disabled and an `nginx.lan` host entry.)

* **Storage & Early Boot (`initrd`):** Built on a LUKS-encrypted Btrfs root filesystem (`allowDiscards = true`) with dedicated `home` and `nix` subvolumes, `compress=zstd:1`, `noatime`, periodic `fstrim`, and a monthly `btrfs.autoScrub` job. The `amdgpu` kernel module is injected directly into `boot.initrd.kernelModules` alongside early console setup (`spleen-12x24` font) to ensure output to external displays during the LUKS passphrase prompt. Impermanence may be a future project, time allowing.

* **Hardware Power & Conservation Management:** Loads the `ideapad_laptop` kernel module and runs a custom oneshot systemd service (`battery-conservation.service`) ordered after `systemd-modules-load.service`, writing `Long_Life` to `/sys/class/power_supply/BAT0/charge_types` to cap battery charging at 80%. Power profiles are managed via `tuned` with `ppdSupport = true` to integrate cleanly with `waybar` and desktop shells, and `logind` ignores lid close on external power (`HandleLidSwitchExternalPower = "ignore"`).

* **Multiuser Isolation:** `henry` is the admin account (`wheel`, `libvirtd`, `networkmanager`, `cdrom`, `scanner`, `lp`), while `nina` is strictly unprivileged (`networkmanager`, `cdrom`, `scanner`, `lp`). Nix daemon access is restricted to `@wheel` via `nix.settings.allowed-users`, keeping `trusted-users` at the default (`root`). `environment.systemPackages` stays minimal (`brightnessctl`, `sbctl`), with user applications installed into per-user profiles.

**Display, Audio & Input Stack:**
* **Plasma Login Manager, Plasma 6 & Niri:** `services.displayManager.plasma-login-manager` provides multiuser session switching with `defaultSession = lib.mkForce "plasma"` (so non-Niri users never land in a bare Niri session, while each user's last selected session is remembered). Both **Plasma 6** (`kde-pim.enable = false`, excluding `elisa` and `qrca`) and **Niri** (`useNautilus = false`) are enabled.

* **PipeWire:** Low-latency audio routing with `rtkit` realtime scheduling, ALSA, and PulseAudio compatibility layers enabled.

* **Peripherals, Auth & Desktop Services:** `fprintd` fingerprint auth, `gnome-keyring`, `flatpak`, `fwupd`, `bluetooth` (`powerOnBoot = false`), `printing` (`startWhenNeeded = true`, `browsed.enable = false`), `ipp-usb`, `sane` (`sane-airscan`, `escl` disabled), `gvfs`, `udisks2`, `upower`, `thunar` (with `thunar-archive-plugin`, `thunar-volman`, `xfconf`, and `tumbler`), and `k3b`.

* **Internationalization & CJK Input:** Extends the base locale with `zh_TW.UTF-8` and `zh_CN.UTF-8`, comprehensive CJK font coverage (`noto-fonts`, `nerd-fonts.jetbrains-mono`, `noto-fonts-cjk-sans`, `noto-fonts-cjk-serif`, `arphic-ukai`, `arphic-uming`, `jigmo`), and `fcitx5` running with its native `waylandFrontend` and Qt6/GTK Chinese addons.

* **Networking & Virtualization:** NetworkManager paired with `systemd-resolved` (with `MulticastDNS = false`) for local DNS caching, `avahi` (`nssmdns4`, `openFirewall = true`) for local mDNS resolution, explicit firewalling, and `tailscale` for mesh networking. Virtualisation is handled via `libvirtd` (`virt-manager` / `kvm-amd`) and rootless `podman` configured with `dockerCompat = true`.


## User Environment (`users/henry/home.nix` & `user-modules/`)

For `henry`, Home Manager is integrated directly as a NixOS module (`useGlobalPkgs = true`, `useUserPackages = true`, `backupFileExtension = "bak"`, with `plasma-manager` in `sharedModules`) so user packages evaluate against the system's `nixpkgs` instance. [`hosts/nixos-yoga/users/henry/home.nix`](hosts/nixos-yoga/users/henry/home.nix) imports [`shared-modules/packages.nix`](shared-modules/packages.nix), [`shared-modules/programs.nix`](shared-modules/programs.nix), and four modularized files under [`hosts/nixos-yoga/users/henry/user-modules/`](hosts/nixos-yoga/users/henry/user-modules/):

* **[`desktop.nix`](hosts/nixos-yoga/users/henry/user-modules/desktop.nix):** Manages Wayland session daemons (`mako`, `hyprpolkitagent`, `wl-clip-persist`, and a custom `niri-float-bitwarden` script) — all gated on `ConditionEnvironment=NIRI_SOCKET` so Niri-only daemons stay out of Plasma 6 — along with `waybar`, `fuzzel`, declarative `xfconf` settings for `thunar` (details view, disabled CSD, `thunar-volman` drive automounting), and `xdg.mimeApps` default associations. For configs requiring live reloading or frequent manual iteration, it uses `config.lib.file.mkOutOfStoreSymlink` with `osConfig.networking.hostName` and `config.home.username` to point `~/.config` entries directly at [`hosts/nixos-yoga/users/henry/dotfiles/`](hosts/nixos-yoga/users/henry/dotfiles/).

* **[`theming.nix`](hosts/nixos-yoga/users/henry/user-modules/theming.nix):** Enforces a unified dark violet theme across GTK, Qt (`qt.platformTheme.name = "kde"`), and Plasma 6 (`plasma-manager`). Configures `Breeze-Dark` / `BreezeDark`, `Papirus-Dark` (violet) icons, `Adwaita` 24px cursor, `Noto Sans` / `JetBrainsMonoNL Nerd Font`, `prefer-dark` in `dconf`, a `#7e57c2` accent color applied via startup script (`plasma-apply-colorscheme`, `priority = 2`, `runAlways = true`), `Chicago.jpg` wallpaper/lockscreen, and Plasma keyboard/touchpad/shortcut/hot-corner/Spectacle parity with Niri.

* **[`programs.nix`](hosts/nixos-yoga/users/henry/user-modules/programs.nix):** Configures workstation apps (`kitty`, `direnv`/`nix-direnv`, `vscodium`, `obs-studio`, `joplin-desktop`, `yt-dlp`, `jq`, `firefox`, `ungoogled-chromium`, `swaylock`, `wiremix`, `qalculate-qt`, `libreoffice-qt`, `distrobox`, `antigravity-cli`; `anki` is temporarily commented out). The shared `bash` module defines rebuild workflow aliases dynamically using the host's `networking.hostName`:

    * `up-live`: `nixos-rebuild switch --flake ~/nixos#${hostName} --sudo` for applying low-risk changes immediately.

    * `up-flake`: Updates `flake.lock` and stages the next boot entry (`nixos-rebuild boot --flake .#${hostName} --sudo`).

    * `up-boot`: Stages higher-risk changes for the next reboot (`nixos-rebuild boot --flake ~/nixos#${hostName} --sudo`) without interrupting the active session.

    * `up-fw`: Refreshes and applies BIOS/EC firmware updates via `fwupdmgr`.

* **[`packages.nix`](hosts/nixos-yoga/users/henry/user-modules/packages.nix):** User-space package declarations (including `kdePackages` such as `breeze`, `breeze.qt5`, `gwenview`, `okular`, `ark`, `kdenlive`, `kate`, and `skanpage`, plus `makemkv`, `pika-backup`, `vlc`, `audacious`, `signal-desktop`, `podman-compose`, `nixfmt`, `ffmpeg-full`, etc.).


## Out-of-Store Dotfiles

There is more not described above and plenty more work to be done. Meanwhile, several configs under [`hosts/nixos-yoga/users/henry/dotfiles/`](hosts/nixos-yoga/users/henry/dotfiles/) remain outside pure Nix — either because no Home Manager module exists, or because frequent manual edits/compositor tweaks make pure Nix translation impractical:

* **Niri ([`dotfiles/niri/config.kdl`](hosts/nixos-yoga/users/henry/dotfiles/niri/config.kdl)):** Scrollable-tiling Wayland compositor config featuring multi-monitor logical coordinate mapping (`eDP-1`, `DP-2`, `HDMI-A-1`), background blur shaders, `caps:ctrl_modifier` XKB remapping, and custom floating window rules that wrap TUI utilities (`wiremix`, `bluetui`, `nmtui`) in centered `kitty --class` popup windows. Includes a custom `jq` + `niri msg` keybind (`Super+Alt+O`) to dynamically query and toggle the laptop's internal `eDP-1` panel even while the screen is locked.

* **Waybar ([`dotfiles/waybar/`](hosts/nixos-yoga/users/henry/dotfiles/waybar/)):** A compact 20px top bar with useful modules (clock, bluetooth, network, CPU, etc.) styled with GTK CSS resets to prevent height clipping, color-coded per-module underlines, and click handlers tied to the floating Kitty TUI rules.

* **Fcitx5 ([`dotfiles/fcitx5/`](hosts/nixos-yoga/users/henry/dotfiles/fcitx5/)):** Pinyin and Traditional/Simplified Chinese (`chttrans` via OpenCC) input method profiles, custom input-method toggle key (`Caps_Lock`, overridden in Niri), and `Noto Sans CJK TC` candidate rendering.

* **Thunar & Pika Backup ([`dotfiles/Thunar/`](hosts/nixos-yoga/users/henry/dotfiles/Thunar/), [`dotfiles/pika-backup/`](hosts/nixos-yoga/users/henry/dotfiles/pika-backup/)):** Custom Thunar actions (`uca.xml`, linked into the store) and Pika Backup config (with transient `history.json` / `schedule_status.json` gitignored).

* **Bonus - Quasi-Declarative Distrobox ([`dotfiles/arch-dev/arch-dev.ini`](hosts/nixos-yoga/users/henry/dotfiles/arch-dev/arch-dev.ini)):** A Podman-backed `distrobox-assemble` manifest (`quay.io/toolbx/arch-toolbox:latest`) that provisions an `arch-dev` build container with its own dedicated home directory (`~/arch-dev`). On creation, it automatically installs compilers and toolchains (`gcc`, `clang`, `llvm`, `gdb`, `valgrind`, `rust`, `uv`, `python`, `nodejs`, `jdk-openjdk`), symlinks host credentials and IDE configs (`.ssh`, `.config/git`, `.gemini`, `VSCodium`), bootstraps `yay-bin` and `vscodium-bin` from the AUR via `init_hooks`, and exports the binaries (`exported_bins`) and VSCodium (`exported_apps`) directly back to the NixOS host. The very same build could very well be implemented in a Containerfile, also. To be clear, the script is *not perfect* and has some security gotchas, so use with caution, but it can meet many needs very well.


## NOTE

This repo is very much a work in progress, so expect frequent changes. Up to this publication, it has been local-only (backed up, of course) but admittedly somewhat lazily-managed (one branch, undescriptive commit messages, and there are crufty comments throughout the codebase which need removing); however, seeing as I want it to be useful for those who follow, I will maintain commit messages better and better-document what has been done up to this point and why as I continually improve this base.

## License

The code and surrounding configurations (and all other files in this repo) are licensed under the [`AGPL v3`](LICENSE) license.
