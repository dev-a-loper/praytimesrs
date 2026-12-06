{
  description = "PrayTimesRust — Muslim prayer times: praytimes lib + praytimes-kit (CLI, HTTP API, notification daemon)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs.lib) genAttrs;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = genAttrs systems;

      # ── packages ──────────────────────────────────────────────────────────
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          praytimes-kit = pkgs.rustPlatform.buildRustPackage {
            pname = "praytimes-kit";
            version = (pkgs.lib.importTOML ./bin/praytimes-kit/Cargo.toml).package.version;

            src = pkgs.lib.cleanSourceWith {
              src = ./.;
              # lib's filter drops `.git` and `result` links; `target` is cargo's build dir
              filter = path: type: baseNameOf path != "target" && pkgs.lib.sources.cleanSourceFilter path type;
            };

            # `cargoLock`, not `cargoHash`: cargoHash vendors the crates with
            # nixpkgs' fetch-cargo-vendor-util, whose hardcoded 2s connect
            # timeout drops on high-latency links; cargoLock fetches each crate
            # with curl (longer timeout, retries).
            cargoLock.lockFile = ./Cargo.lock;

            meta = {
              description = "Muslim prayer times calculation and scheduling toolkit";
              homepage = "https://github.com/dev-a-loper/praytimesrs";
              license = pkgs.lib.licenses.gpl3Only;
              mainProgram = "praytimes-kit";
              platforms = pkgs.lib.platforms.linux;
            };
          };
        in
        {
          inherit praytimes-kit;
          default = praytimes-kit;
        }
      );
    in
    {
      inherit packages;

      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              cargo
              rustc
              rustfmt
              clippy
              rust-analyzer
            ];
          };
        }
      );
    };
}
