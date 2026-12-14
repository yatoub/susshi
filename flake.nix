{
  description = "Susshi - terminal SSH connection manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        packages.default = pkgs.rustPlatform.buildRustPackage {
          pname = "susshi";
          version = (builtins.fromTOML (builtins.readFile ./Cargo.toml)).package.version;

          src = pkgs.lib.cleanSource ./.;

          cargoLock = {
            lockFile = ./Cargo.lock;
          };

          # Unit tests are exercised by the "Tests" CI job; skip them here since
          # some rely on FHS paths (e.g. /usr/bin/true) unavailable in the Nix
          # build sandbox.
          doCheck = false;

          nativeBuildInputs = [ pkgs.pkg-config ];

          # nixpkgs' cargo hook asks aws-lc-sys (pulled in by ureq through
          # rustls) for a system AWS-LC. Build the copy bundled in the crate
          # instead, as every other target does.
          preBuild = ''
            export AWS_LC_SYS_USE_SYSTEM=0
          '';

          buildInputs = [ pkgs.openssl ]
            ++ pkgs.lib.optionals pkgs.stdenv.isDarwin [
              pkgs.darwin.apple_sdk.frameworks.Security
              pkgs.darwin.apple_sdk.frameworks.SystemConfiguration
            ];

          meta = with pkgs.lib; {
            description = "Terminal SSH manager with YAML inventories, multi-hop jump hosts, Wallix bastion, tunnels, SCP, and Catppuccin TUI";
            homepage = "https://yatoub.github.io/susshi/";
            license = licenses.mit;
            mainProgram = "susshi";
          };
        };

        devShells.default = pkgs.mkShell {
          inputsFrom = [ self.packages.${system}.default ];
          packages = [ pkgs.cargo-llvm-cov ];
        };
      });
}
