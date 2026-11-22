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
      # The version is written once, in Directory.Build.props (<Version>).
      version = builtins.head (
        builtins.match ".*<Version>([^<]+)</Version>.*" (builtins.readFile ./Directory.Build.props)
      );
    in
    {
      # `nix build` produces the program and runs all tests, including the full e2e suite.
      packages = forAllSystems (pkgs: {
        default = pkgs.buildDotnetModule {
          pname = "projectname";
          inherit version;
          src = ./.;

          projectFile = "src/Projectname/Projectname.csproj";
          testProjectFile = "tests/Projectname.E2E/Projectname.E2E.csproj";
          doCheck = true;

          # NuGet lock for the sandboxed build. Updated by `task deps`.
          nugetDeps = ./deps.json;

          dotnet-sdk = pkgs.dotnetCorePackages.sdk_10_0;

          # The nixpkgs check hook calls `dotnet test` in the VSTest style, which xUnit v3 on
          # .NET 10 no longer supports (global.json opts into Microsoft.Testing.Platform).
          # Run the full suite the same way the Taskfile does.
          checkPhase = ''
            runHook preCheck
            dotnet test --no-build --no-restore --configuration Release \
              --runtime ${pkgs.dotnetCorePackages.systemToDotnetRid pkgs.stdenv.hostPlatform.system} \
              --project tests/Projectname.E2E/Projectname.E2E.csproj
            runHook postCheck
          '';

          executables = [ "projectname" ];
          meta = {
            mainProgram = "projectname";
            platforms = systems;
          };
        };
      });

      # Every tool the project needs. Nothing is installed globally.
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            dotnetCorePackages.sdk_10_0

            go-task

            mermaid-canvas.packages.${pkgs.stdenv.hostPlatform.system}.default
            git-cliff
            lefthook

            ripgrep
            fd
            jq
          ];

          env = {
            DOTNET_CLI_TELEMETRY_OPTOUT = "1";
            DOTNET_NOLOGO = "1";
          };
        };
      });
    };
}
