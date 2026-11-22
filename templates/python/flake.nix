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
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # Prototype stack: dev shell only, no nix package.
      # Every tool the project needs. Nothing is installed globally.
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            python3
            uv
            ruff
            pyright

            go-task

            mermaid-canvas.packages.${pkgs.stdenv.hostPlatform.system}.default
            git-cliff
            lefthook

            ripgrep
            fd
            jq
          ];

          env = {
            # uv must use the interpreter from nixpkgs. Downloaded interpreters do not run on NixOS.
            UV_PYTHON_DOWNLOADS = "never";
            UV_PYTHON = pkgs.python3.interpreter;
          };
        };
      });
    };
}
