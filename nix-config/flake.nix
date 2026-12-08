{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/674a2028661e550a97400c1cc992b9cca9a668a1"; # nixpkgs-unstable @ 2026-10-24

    home-manager = {
      url = "github:nix-community/home-manager/b477e688fdb29844e805cc87dd2417875fbdb853"; # pinned 2026-12-08
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/14eac95b1e36fede3d2c7e4f4c659b2ceb5307c1"; # pinned 2026-12-08

    agenix = {
      url = "github:ryantm/agenix/60b6a60f2503f93d131b74c2f7f8600dc6ffbb28"; # pinned 2026-12-08
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko/b4b178f363e2e301a6137d734414b1c0182690aa"; # pinned 2026-12-08
      inputs.nixpkgs.follows = "nixpkgs";
    };

    typerighter = {
      url = "github:huydo862003/typerighter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, nixos-hardware, agenix, disko, typerighter }:
    let
      lib = nixpkgs.lib;
      hosts = [ "x86_64-linux" ];
      hostname = "hell";
      default-username = "huydna";
      other-pkgs = {
        typedown-lsp = typerighter.packages.x86_64-linux.typedown-lsp;
      };
    in
    {
      # NixOS configurations
      nixosConfigurations = lib.foldl
        (res: arch:
          lib.recursiveUpdate res {
            ${arch} = nixpkgs.lib.nixosSystem {
              system = arch;
              specialArgs = {
                inherit arch hostname default-username other-pkgs;
                inherit nixos-hardware agenix;
                inputs = { inherit self nixpkgs home-manager nixos-hardware agenix disko; };
              };
              modules = [
                # Configure nixpkgs
                {
                  nixpkgs.overlays = (import ./overlays);
                  nixpkgs.config.allowUnfree = true;
                }

                # Agenix module
                agenix.nixosModules.default

                # Home Manager module
                home-manager.nixosModules.home-manager
                {
                  home-manager.useGlobalPkgs = true;
                  home-manager.useUserPackages = true;
                  home-manager.backupFileExtension = "backup";
                  home-manager.extraSpecialArgs = {
                    inherit default-username;
                  };
                  home-manager.users.${default-username} = import ./home/${default-username};
                }

                # Host configuration
                ./hosts
              ];
            };
          })
        { }
        hosts;

      # Formatter for `nix fmt`
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;

      # Checks for CI
      checks.x86_64-linux = {
        build = self.nixosConfigurations.x86_64-linux.config.system.build.toplevel;
      };
    };
}