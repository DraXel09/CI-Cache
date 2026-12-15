{
  description = "CI-Cache: build external flakes and push binaries to Cachix (draxel)";
  
  nixConfig = {
    extra-substituters = [ "https://draxel.cachix.org" ];
    extra-trusted-public-keys = [
      "draxel.cachix.org-1:GLluFcIMSqul3ZkAywCA/txyxuAYM4IbGBH6e8fS9RQ="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # External packages
    heronite.url = "github:RafaelGoulartB/Heronite";
    mako-nix.url = "github:Daaboulex/mako-nix";
  };

  outputs =
   {
      self,
      nixpkgs,
      heronite,
      mako-nix,
      ...
    }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system: {
        # Heronite
        heronite = heronite.packages.${system}.heronite;
        # Mako
        mako-renderer = mako-nix.packages.${system}.mako-renderer;
      });
      checks = forAllSystems (system: self.packages.${system});
    };
}
