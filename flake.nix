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
    heronite = {
      url = "github:RafaelGoulartB/Heronite";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, heronite }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system: {
        # Heronite
        heronite = heronite.packages.${system}.heronite;
        heronite-minimal = heronite.packages.${system}.heronite-minimal;
      });
      checks = forAllSystems (system: self.packages.${system});
    };
}
