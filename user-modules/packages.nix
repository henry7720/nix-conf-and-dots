{ config, pkgs, ... }:

{
  home.packages =
    (with pkgs; [
      playerctl
      bluetui
      swaybg
      wl-clipboard
      jq
      xwayland-satellite
      trashy

      makemkv
      pika-backup
      xournalpp
      freefilesync
      filezilla
      krita
      remmina
      qbittorrent
      mkvtoolnix
      vlc
      audacious
      signal-desktop
      podman-compose
      nixfmt

      # Compilers & Toolchains
      #gcc
      #gnumake           # make
      #clang
      #llvm
      #gdb
      #valgrind
      #rustc
      #cargo             # rust ecosystem

      # Runtimes & Languages
      #python3
      #uv
      #nodejs            # includes npm in nixpkgs
      #jdk               # jdk-openjdk

      # Media & Utilities
      ffmpeg-full
    ])
    # group kdePackages for cleanliness
    ++ (with pkgs.kdePackages; [
      breeze-gtk
      breeze
      breeze.qt5
      isoimagewriter
      gwenview
      okular
      kclock
      kcharselect
      ark
      kdenlive
      kate
      (skanpage.override {
        tesseractLanguages = [
          "eng"
          # "chi_sim"
          # "chi_tra"
        ]; # or null to include all languages
      })
    ]);
}
