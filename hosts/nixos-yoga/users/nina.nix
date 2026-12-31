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
      # Kept per-user so Nina doesn't depend on Henry's HM configs
      firefox
      git
      gh
      # Kept per-user to avoid polluting system PATH for direnv/Distrobox workflows
      python3
      uv
      antigravity-ide-fhs
      claude-code
    ];
  };
}
