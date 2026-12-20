{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [ "aarch64-darwin" "aarch64-linux" "x86_64-linux" ];
    in
    {
      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          llvm = pkgs.rustc.llvmPackages.llvm;
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.cargo
              pkgs.rustc
              pkgs.clippy
              pkgs.rustfmt
              pkgs.rust-analyzer
              pkgs.cargo-llvm-cov
              pkgs.just
              # Lua with the modules the Al programs require: fennel, and
              # lsqlite3 for the store. withPackages wraps `lua` and
              # `fennel` so that both find the modules.
              (pkgs.lua5_4.withPackages (ps: [
                ps.fennel
                ps.lsqlite3
              ]))
            ];

            # Without rustup's llvm-tools, cargo-llvm-cov needs the LLVM that rustc was built with.
            LLVM_COV = "${llvm}/bin/llvm-cov";
            LLVM_PROFDATA = "${llvm}/bin/llvm-profdata";

            RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
          };
        });
    };
}
