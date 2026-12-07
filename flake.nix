{
  description = "Git Archive helper for creating clean code snapshots or full repository backups";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.stdenvNoCC.mkDerivation {
            pname = "garc";
            version = self.dirtyShortRev or self.shortRev or "dirty";
            src = ./.;

            dontBuild = true;

            installPhase = ''
              runHook preInstall
              install -Dm755 garc.sh $out/bin/garc
              runHook postInstall
            '';

            meta = {
              description = "Git Archive helper for snapshots and full repository backups";
              homepage = "https://github.com/algono/garc";
              mainProgram = "garc";
            };
          };
        });
    };
}
