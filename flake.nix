{
  description = "mhsync";

  inputs = {
    # Nix Inputs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    hwsl2-haskell.url = "git+https://github.com/mangoiv/hwsl2-haskell?submodules=1&ref=mangoiv/newer-ghc-compat";
    hwsl2-haskell.flake = false;
  };

  outputs = {
    self,
      nixpkgs,
      hwsl2-haskell,
  }:
    let
      forAllSystems = function:
        nixpkgs.lib.genAttrs [
          "x86_64-linux"
          "aarch64-linux"
          "x86_64-darwin"
          "aarch64-darwin"
        ] (system: function rec {
          inherit system;
          compilerVersion = "ghc984";
          pkgs = nixpkgs.legacyPackages.${system};
          hsPkgs = pkgs.haskell.packages.${compilerVersion}.override {
            overrides = hfinal: hprev: {
              mhsync = hfinal.callCabal2nix "mhsync" ./. {};
              hwsl2 = hfinal.callCabal2nix "hwsl2" hwsl2-haskell {};
            };
          };
        });
    in
      {
        # nix fmt
        formatter = forAllSystems ({pkgs, ...}: pkgs.alejandra);

        # nix develop
        devShell = forAllSystems ({hsPkgs, pkgs, ...}:
          hsPkgs.shellFor {
            # withHoogle = true;
            packages = p: [
              p.mhsync
            ];
            buildInputs = with pkgs;
              [
                hsPkgs.haskell-language-server
                haskellPackages.cabal-install
                cabal2nix
                haskellPackages.ghcid
                haskellPackages.fourmolu
                haskellPackages.cabal-fmt
              ]
              ++ (builtins.attrValues (import ./scripts.nix {s = pkgs.writeShellScriptBin;}));
          });

        # nix build
        packages = forAllSystems ({hsPkgs, ...}: {
          mhsync = hsPkgs.mhsync;
          default = hsPkgs.mhsync;
          # hwsl2.source = hwsl2;

        });

        # You can't build the mhsync package as a check because of IFD in cabal2nix
        checks = {};

        # nix run
        apps = forAllSystems ({system, ...}: {
          mhsync = {
            type = "app";
            program = "${self.packages.${system}.mhsync}/bin/mhsync";
          };
          default = self.apps.${system}.mhsync;
        });
      };
}
