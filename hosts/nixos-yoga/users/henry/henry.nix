{ ... }:
{
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users = {
    "henry" = {
      isNormalUser = true;
      description = "Henry";
      extraGroups = [
        "networkmanager"
        "wheel"
        "cdrom"
        "libvirtd"
        "scanner"
        "lp"
      ];
    };
  };
}
