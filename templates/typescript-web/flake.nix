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
      # Web stack: dev shell only, no nix package. The deployable is a container image.
      # Every tool the project needs. Nothing is installed globally.
      devShells = forAllSystems (
        pkgs:
        let
          # Playwright never downloads browsers on NixOS: they come from nixpkgs.
          # The npm package @playwright/test must have exactly this version
          # (pkgs.playwright-driver.version), see docs/project.md.
          browsers = pkgs.playwright-driver.browsers.override {
            withFirefox = false;
            withWebkit = false;
          };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              bun
              # Runs the Playwright test runner and the Vite CLI.
              nodejs
              # Tools with native binaries come from nixpkgs, not from npm.
              biome
              typescript

              go-task

              mermaid-canvas.packages.${pkgs.stdenv.hostPlatform.system}.default
              git-cliff
              lefthook

              ripgrep
              fd
              jq
            ];

            PLAYWRIGHT_BROWSERS_PATH = "${browsers}";
            # `task e2e` compares this with @playwright/test in package.json.
            PLAYWRIGHT_VERSION = pkgs.playwright-driver.version;
            PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";
            PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
          };
        }
      );
    };
}
