{
  description = "Unified NixOS and Home Manager Flake";
  # for using flakes and NO channels:
  # sudo nix-channel --list
  # sudo nix-channel --remove nixos
  # sudo rm -f /nix/var/nix/profiles/per-user/root/channels* /root/.nix-channels
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.11";

    # nix-flatpak.url = "github:gmodena/nix-flatpak?ref=latest";

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager-stable = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      lanzaboote,
      home-manager,
      home-manager-stable,
      plasma-manager,
      #nix-flatpak,
      ...
    }@inputs:
    {
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;

      nixosConfigurations = {
        # Matches networking.hostName = "nixos-yoga" in configuration.nix
        nixos-yoga = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/nixos-yoga/configuration.nix

            lanzaboote.nixosModules.lanzaboote

            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                backupFileExtension = "bak";
                useUserPackages = true;
                # extraSpecialArgs = { inherit inputs; };
                users.henry = ./hosts/nixos-yoga/users/henry/home.nix;
                # sharedModules = [ nix-flatpak.homeManagerModules.nix-flatpak ];
                sharedModules = [ plasma-manager.homeModules.plasma-manager ];
              };
            }
          ];
        };

        k8s-host1 = nixpkgs-stable.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/k8s-host1/configuration.nix

            home-manager-stable.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                backupFileExtension = "bak";
                useUserPackages = true;
                users.host1 = ./hosts/k8s-host1/home.nix;
              };
            }
          ];
        };

        k8s-host3 = nixpkgs-stable.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/k8s-host3/configuration.nix

            home-manager-stable.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                backupFileExtension = "bak";
                useUserPackages = true;
                users.host3 = ./hosts/k8s-host3/home.nix;
              };
            }
          ];
        };
      };
    };
}
