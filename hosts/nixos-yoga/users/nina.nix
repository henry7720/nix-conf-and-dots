{ pkgs, ... }:

{
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."nina" = {
    isNormalUser = true;
    description = "Nina";
    extraGroups = [
      "networkmanager"
      "cdrom"
      "scanner"
      "lp"
    ];
    packages = with pkgs; [
      vlc
      libreoffice-qt
      firefox
      ungoogled-chromium
      qalculate-qt
      audacious
      podman-compose
      distrobox
      git
      gh
      gcc
      gnumake # make
      clang
      llvm
      gdb
      valgrind
      rustc
      cargo # rust ecosystem
      python3
      uv
      nodejs # includes npm in nixpkgs
      jdk # jdk-openjdk
      antigravity-ide-fhs
      claude-code
      pika-backup
    ];
  };
}
