# NixOS Configuration + Dot Files

Enclosed in this repo are my configurations for my [`NixOS`](https://nixos.org/) machines (`nixos-yoga`, `k8s-host3`, `k8s-host1`), Infrastructure-as-Code-managed via a unified Flake architecture ([`flake.nix`](flake.nix)). It combines system-level NixOS configurations, shared cross-host modules ([`shared-modules/`](shared-modules/)), and user-space Home Manager modules, with version-locking a la [`flake.lock`](flake.lock) and [`nixpkgs`](https://github.com/NixOS/nixpkgs) inputs (`nixos-unstable` via `inputs.nixpkgs.follows`) across all dependencies to prevent evaluation drift and ensure single-source reproducibility.

UEFI Secure Boot is implemented on `nixos-yoga` with custom keys generated via `sbctl` and by replacing standard `systemd-boot` (`lib.mkForce false`) with the [`lanzaboote`](https://github.com/nix-community/lanzaboote) module for signed UKI/boot generation management (while server hosts like `k8s-host1` use standard `systemd-boot`). [`nix-flatpak`](https://github.com/gmodena/nix-flatpak) is also stubbed out (currently commented out) in [`flake.nix`](flake.nix) for optional declarative Flatpak management.

One feature I have loved is that the Nix language has an elegance in that it has a capability of being self-documenting in some instances. While the syntax and features of the language are specialized, the language has grown on me and it will on you also.

It has been an amazing learning experience diving into the declarative world, having used both Arch and [`fedora-bootc`-enabled systems](https://github.com/henry7720/fedora-atomic-container-setup) with custom `Containerfile`-based builds/managed servers, along with others such as Debian and FreeBSD in desktop and server forms.


## Multi-Host & Shared Module Layout

Configurations are split between reusable modules under [`shared-modules/`](shared-modules/) and per-device definitions under [`hosts/`](hosts/):

* **[`shared-modules/common.nix`](shared-modules/common.nix):** Baseline system configuration shared by all hosts — zram swap and `vm.*` sysctl tuning, early `spleen-12x24` console setup, Nix flake settings (`auto-optimise-store`, weekly GC, pinned `nixpkgs` registry), `America/New_York` timezone, `en_US.UTF-8` locale, `nix-ld`, `systemd-oomd`, `tailscale`, and `allowUnfree`.

* **[`shared-modules/programs.nix`](shared-modules/programs.nix):** Shared Home Manager CLI setup — `bash` (with custom prompt and `osConfig.networking.hostName`-aware rebuild aliases), `helix` (default editor), `git`, `gh` credential helper, and `btop`.

* **[`shared-modules/servers/`](shared-modules/servers/):** Server-only shared modules:
  * **[`servers/common.nix`](shared-modules/servers/common.nix):** Sets `boot.kernelPackages = pkgs.linuxPackages` and opens the Tailscale UDP port (`openFirewall = true`).
  * **[`servers/packages.nix`](shared-modules/servers/packages.nix):** Shared Home Manager server packages (`curl`).
  * **[`servers/k3s/common.nix`](shared-modules/servers/k3s/common.nix):** Shared K3s HA server settings (`services.k3s` with `role = "server"` and `gracefulNodeShutdown.enable = true`), Tailscale SSH (`extraSetFlags = [ "--ssh" ]`), and NixOS firewall rules (API `6443`, etcd `2379`–`2380`, kubelet `10250`, Flannel VXLAN/WireGuard UDP ports, trusted `cni0`/`flannel.1` interfaces, and pod/service CIDRs `10.42.0.0/16` & `10.43.0.0/16`).

* **[`hosts/nixos-yoga/`](hosts/nixos-yoga/):** Primary workstation/laptop (`configuration.nix`, `hardware-configuration.nix`, `home.nix`, `user-modules/`, and `dotfiles/`).

* **[`hosts/k8s-host1/`](hosts/k8s-host1/):** Additional K3s HA server (`configuration.nix` with `serverAddr`, `tokenFile`, `systemd-boot`, and `home.nix` importing the shared CLI and server packages).

* **[`hosts/k8s-host3/`](hosts/k8s-host3/):** First K3s HA bootstrap server (`configuration.nix` with `clusterInit = true`, `tokenFile`, `systemd-boot`, and `home.nix` importing the shared CLI and server packages).


## System Architecture (`nixos-yoga`)

As a principle, each host's `configuration.nix` (such as [`hosts/nixos-yoga/configuration.nix`](hosts/nixos-yoga/configuration.nix)) is focused on software interacting with hardware, kernel interfaces, and components requiring root privileges (system daemons, boot, storage, and virtualization), alongside a per-device [`hardware-configuration.nix`](hosts/nixos-yoga/hardware-configuration.nix) generated via `nixos-generate-config`.

* **Storage & Early Boot (`initrd`):** Built on a LUKS-encrypted Btrfs root filesystem with dedicated `home` and `nix` subvolumes, `zstd:1` compression, `noatime`, and a monthly `btrfs.autoScrub` job. The `amdgpu` kernel module is injected directly into `boot.initrd.kernelModules` alongside early console setup (`spleen-12x24` font) to ensure output to external displays during the LUKS passphrase prompt. Impermanence may be a future project, time allowing.

* **Hardware Power & Conservation Management:** Loads the `ideapad_laptop` kernel module and runs a custom oneshot systemd service (`battery-conservation.service`) ordered after `systemd-modules-load.service`, writing `Long_Life` to `/sys/class/power_supply/BAT0/charge_types` to cap battery charging at 80%. Power profiles are managed via `tuned` with `ppdSupport = true` to integrate cleanly with `waybar` and desktop shells.

**Display, Audio & Input Stack:**
* **Greetd & Niri:** `greetd` launches `tuigreet` into a `niri-session` Wayland compositor.

* **PipeWire:** Low-latency audio routing with `rtkit` realtime scheduling, ALSA, and PulseAudio compatibility layers enabled (`pulseaudio.enable = false`).

* **Internationalization & CJK Input:** Extends the base locale with `zh_TW.UTF-8` and `zh_CN.UTF-8`, comprehensive CJK font coverage (`noto-fonts-cjk-sans`, `noto-fonts-cjk-serif`, `arphic-ukai`, `arphic-uming`, `jigmo`), and `fcitx5` running with its native `waylandFrontend` and Qt6/GTK Chinese addons.

* **Networking & Virtualization:** NetworkManager paired with `systemd-resolved` (with `MulticastDNS = false`) for local DNS caching, `avahi` (`nssmdns4`) for local mDNS resolution, and `tailscale` for mesh networking. Virtualisation is handled via `libvirtd` (`virt-manager` / `kvm-amd`) and rootless `podman` configured with `dockerCompat = true`.


## User Environment (`home.nix` & `user-modules/`)

For user profiles, I use Home Manager integrated directly as a NixOS module (`useGlobalPkgs = true`, `useUserPackages = true`) so user packages evaluate against the system's `nixpkgs` instance. [`hosts/nixos-yoga/home.nix`](hosts/nixos-yoga/home.nix) imports four modularized files under [`hosts/nixos-yoga/user-modules/`](hosts/nixos-yoga/user-modules/):

* **[`desktop.nix`](hosts/nixos-yoga/user-modules/desktop.nix):** Manages Wayland session daemons (`mako` notification daemon, `hyprpolkitagent`, `waybar`, and `fuzzel` application launcher), declarative `xfconf` settings for `thunar` (details view, disabled CSD, `thunar-volman` drive automounting), and `xdg.mimeApps` default associations. For configs requiring live reloading or frequent manual iteration, it uses `config.lib.file.mkOutOfStoreSymlink` with `osConfig.networking.hostName` to point `~/.config` entries directly at [`hosts/nixos-yoga/dotfiles/`](hosts/nixos-yoga/dotfiles/).

* **[`theming.nix`](hosts/nixos-yoga/user-modules/theming.nix):** Enforces a unified dark theme across toolkits. Configures `Breeze-Dark` and `Papirus-Dark` (violet) icons for GTK and Qt (`qt5ct` / `qt6ct`), sets `prefer-dark` in `dconf`, and dynamically constructs `~/.config/kdeglobals` using `pkgs.concatText` to merge upstream `BreezeDark.colors` with custom `[Icons]`, `[KDE]`, and `[UiSettings]` blocks.

* **[`programs.nix`](hosts/nixos-yoga/user-modules/programs.nix):** Imports [`shared-modules/programs.nix`](shared-modules/programs.nix) and adds desktop/workstation programs (`kitty`, `direnv`/`nix-direnv`, `vscodium`, `obs-studio`, `joplin-desktop`, `anki`, `yt-dlp`, `firefox`, `ungoogled-chromium`, `swaylock`, `wiremix`, `qalculate-qt`, `libreoffice-qt`, `distrobox`, `antigravity-cli`). The shared `bash` module defines rebuild workflow aliases dynamically using the host's `networking.hostName`:

    * `up-live`: `nixos-rebuild switch --flake ~/nixos#${hostName} --sudo` for applying low-risk changes immediately.

    * `up-flake`: Updates `flake.lock` and stages the next boot entry (`nixos-rebuild boot --flake .#${hostName} --sudo`).

    * `up-boot`: Stages higher-risk changes for the next reboot (`nixos-rebuild boot --flake ~/nixos#${hostName} --sudo`) without interrupting the active session.

    * `up-fw`: Refreshes and applies BIOS/EC firmware updates via `fwupdmgr`.

* **[`packages.nix`](hosts/nixos-yoga/user-modules/packages.nix):** User-space package declarations (including `kdePackages`, `makemkv`, `pika-backup`, `vlc`, `audacious`, etc.).


## Out-of-Store Dotfiles

There is more not described above and plenty more work to be done. Meanwhile, there are various counterexamples in [`hosts/nixos-yoga/dotfiles/`](hosts/nixos-yoga/dotfiles/) that remain separated from my Nix-based configuration -- either because no Home Manager module exists, or because frequent manual edits/compositor tweaks make pure Nix translation impractical:

* **Niri ([`dotfiles/niri/config.kdl`](hosts/nixos-yoga/dotfiles/niri/config.kdl)):** Scrollable-tiling Wayland compositor config featuring multi-monitor logical coordinate mapping (`eDP-1`, `DP-2`, `HDMI-A-1`), background blur shaders, `caps:ctrl_modifier` XKB remapping, and custom floating window rules that wrap TUI utilities (`wiremix`, `bluetui`, `nmtui`) in centered `kitty --class` popup windows. Includes a custom `jq` + `niri msg` keybind (`Super+Alt+O`) to dynamically query and toggle the laptop's internal `eDP-1` panel even while the screen is locked.

* **Waybar ([`dotfiles/waybar/`](hosts/nixos-yoga/dotfiles/waybar/)):** A compact 20px top bar with useful modules, such as clock/bluetooth/network/CPU, etc. styled with GTK CSS resets to prevent height clipping, color-coded per-module underlines, and click handlers tied to the floating Kitty TUI rules.

* **Fcitx5 ([`dotfiles/fcitx5/`](hosts/nixos-yoga/dotfiles/fcitx5/)):** Pinyin and Traditional/Simplified Chinese (`chttrans` via OpenCC) input method profiles, custom input-method toggle key of (`Caps_Lock`) matching mainland Chinese conventions (default function overridden in Niri), and `Noto Sans CJK TC` candidate rendering.

* **Bonus - Quasi-Declarative Distrobox ([`dotfiles/arch-dev/arch-dev.ini`](hosts/nixos-yoga/dotfiles/arch-dev/arch-dev.ini)):** A Podman-backed `distrobox-assemble` manifest (`quay.io/toolbx/arch-toolbox:latest`) that provisions an `arch-dev` build container with its own dedicated home directory (`~/arch-dev`). On creation, it automatically installs compilers and toolchains (`gcc`, `clang`, `llvm`, `gdb`, `valgrind`, `rust`, `uv`, `python`, `nodejs`, `jdk-openjdk`), symlinks host credentials and IDE configs (`.ssh`, `.config/git`, `.gemini`, `VSCodium`), bootstraps `yay-bin` and `vscodium-bin` from the AUR via `init_hooks`, and exports the binaries (`exported_bins`) and VSCodium (`exported_apps`) directly back to the NixOS host. The very same build could very well be implemented in a Containerfile, also. To be clear, the script is *not perfect* and has some security gotchas, so use with caution, but it can meet many needs very well.


## NOTE

This repo is very much a work in progress, so expect frequent changes. Up to this publication, it has been local-only (backed up, of course) but admittedly somewhat lazily-managed (one branch, undescriptive commit messages, and there are crufty comments throughout the codebase which need removing); however, seeing as I want it to be useful for those who follow, I will maintain commit messages better and better-document what has been done up to this point and why as I continually improve this base.

## License

The code and surrounding configurations (and all other files in this repo) are licensed under the [`AGPL v3`](LICENSE) license.
