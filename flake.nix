{
  description = "Project templates for Claude Code on NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # Shown by `nix flake init` after the files are copied.
      welcome = extra: ''
        # Next steps

        1. `nix develop -c task init NAME=<name>${extra}`
        2. `direnv allow`
        3. Fill in `docs/project.md`, then `task check` and make the first commit.

        The rules for Claude Code are in `CLAUDE.md`.
      '';
    in
    {
      # Replaces the files of the standard that are identical in every project.
      apps = forAllSystems (pkgs: {
        update = {
          type = "app";
          meta.description = "Replace CLAUDE.md, the agent definitions and the task and handoff templates of a project";
          program = "${pkgs.writeShellScript "update-standard" ''
            set -euo pipefail
            [ -f CLAUDE.md ] && [ -d .claude/agents ] || {
              echo "update: run this in the root of a project made from these templates" >&2
              exit 1
            }
            src=${./common}
            install -m 644 "$src/CLAUDE.md" CLAUDE.md
            install -m 644 "$src"/.claude/agents/*.md .claude/agents/
            install -Dm 644 "$src/handoffs/TEMPLATE.md" handoffs/TEMPLATE.md
            install -Dm 644 "$src/tasks/TEMPLATE.md" tasks/TEMPLATE.md
            git status --short 2>/dev/null || true
          ''}";
        };
      });

      templates = {
        default = self.templates.go;

        go = {
          path = ./templates/go;
          description = "Go CLI or service (default stack): cobra, testscript e2e, nix package";
          welcomeText = welcome " [MODULE=<go module path>]";
        };
        tinygo = {
          path = ./templates/tinygo;
          description = "Microcontroller firmware in Go with TinyGo (default board pico): QEMU e2e, nix package builds the .uf2";
          welcomeText = welcome " [MODULE=<go module path>]";
        };
        rust = {
          path = ./templates/rust;
          description = "Rust CLI (low level or performance critical): clap, assert_cmd e2e, nix package";
          welcomeText = welcome "";
        };
        dotnet = {
          path = ./templates/dotnet;
          description = "C# CLI on .NET 10 LTS (mods, .NET libraries): System.CommandLine, xUnit e2e, nix package";
          welcomeText = welcome "";
        };
        python = {
          path = ./templates/python;
          description = "Python prototype: uv, ruff, pyright, pytest e2e, dev shell only";
          welcomeText = welcome "";
        };
        typescript = {
          path = ./templates/typescript;
          description = "TypeScript prototype on bun: biome, tsc, bun test e2e, dev shell only";
          welcomeText = welcome "";
        };
        typescript-web = {
          path = ./templates/typescript-web;
          description = "Website or web app: React + Vite frontend, Bun.serve server, biome, tsc, Playwright e2e, dev shell only";
          welcomeText = welcome "";
        };
        flutter = {
          path = ./templates/flutter;
          description = "Flutter Android app: Android SDK from nixpkgs, integration_test e2e, dev shell only";
          welcomeText = welcome " [ORG=<reverse domain>]";
        };

        micropython = {
          path = ./templates/micropython;
          description = "MicroPython project setup with Nix";
        };
      };
    };
}
