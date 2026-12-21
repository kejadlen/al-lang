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
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.just
              # Lays out what `al show` prints.
              pkgs.fnlfmt
              # Lua with the modules the Al programs require: fennel, and
              # lsqlite3 for the store. withPackages wraps `lua` and
              # `fennel` so that both find the modules.
              (pkgs.lua5_4.withPackages (ps: [
                ps.fennel
                ps.lsqlite3
              ]))
            ];
          };
        });
    };
}
