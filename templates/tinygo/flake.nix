{
  description = "projectname";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  # Obsidian canvases from the Mermaid flowcharts in docs/ (task docs:canvas).
  inputs.mermaid-canvas = {
    url = "github:Nifri2/mermaid-canvas";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      mermaid-canvas,
    }:
    let
      version = "0.1.0";

      # The board. Every task, the package and the editor setup read it from here.
      # List all targets with `tinygo targets`.
      target = "pico";

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # TinyGo is built against one Go release. Every Go tool in this flake must use the
      # same one, otherwise the compiler rejects TinyGo's standard library.
      goFor = pkgs: pkgs.tinygo.go;
    in
    {
      # `nix build` produces result/projectname.uf2 and runs all tests, including the e2e suite.
      packages = forAllSystems (pkgs: {
        default = (pkgs.buildGoModule.override { go = goFor pkgs; }) {
          pname = "projectname";
          inherit version;
          src = ./.;

          # Updated by `task hash`. Run it after every go.mod or go.sum change.
          # null means: no dependencies.
          vendorHash = null;

          nativeBuildInputs = with pkgs; [
            tinygo
            qemu
          ];

          # TinyGo writes its merged GOROOT and build cache below $HOME.
          preBuild = ''
            export HOME=$TMPDIR
          '';

          buildPhase = ''
            runHook preBuild
            tinygo build -target=${target} -o projectname.uf2 .
            runHook postBuild
          '';

          checkPhase = ''
            runHook preCheck
            go test -count=1 ./...
            tinygo test -target=cortex-m-qemu ./internal/... ./e2e/...
            runHook postCheck
          '';

          installPhase = ''
            runHook preInstall
            install -Dm644 projectname.uf2 $out/projectname.uf2
            runHook postInstall
          '';
        };
      });

      # Every tool the project needs. Nothing is installed globally.
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            (goFor pkgs)
            tinygo
            gopls
            golangci-lint
            # Runs the e2e suite on an emulated Cortex-M (target cortex-m-qemu).
            qemu

            go-task

            mermaid-canvas.packages.${pkgs.stdenv.hostPlatform.system}.default
            git-cliff
            lefthook

            ripgrep
            fd
            jq
          ];

          TINYGO_TARGET = target;

          # Editor support: gopls must see TinyGo's GOROOT (with `machine`), GOOS, GOARCH and
          # build tags of the target. They are exported under TINYGO_* names, so plain `go`
          # in this shell keeps working for host tests. .vscode/settings.json maps them into
          # the Go extension. The GOROOT is a cache path, so it is computed here, not committed.
          shellHook = ''
            if info=$(tinygo info -json "$TINYGO_TARGET" 2>/dev/null); then
              export TINYGO_GOROOT=$(jq -r .goroot <<<"$info")
              export TINYGO_GOOS=$(jq -r .goos <<<"$info")
              export TINYGO_GOARCH=$(jq -r .goarch <<<"$info")
              export TINYGO_TAGS=$(jq -r '.build_tags | join(",")' <<<"$info")
            else
              echo "tinygo info failed for target '$TINYGO_TARGET': editor support is off" >&2
            fi
          '';
        };
      });
    };
}
