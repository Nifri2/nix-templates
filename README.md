# Nix Project Templates

Project templates for working with Claude Code on NixOS. Every template ships the same
project standard (`CLAUDE.md`), a flake with a dev shell, a Taskfile, git hooks, a changelog
config, agent and skill definitions and a walking skeleton with one passing e2e test.

## Quick start

```sh
mkdir my-tool && cd my-tool
nix flake init --refresh -t github:Nifri2/nix-templates#go
nix develop -c task init NAME=my-tool MODULE=github.com/Nifri2/my-tool
direnv allow
```

`task init` renames the placeholder, resolves dependencies, installs the git hooks, stages
everything and then removes itself. After that: fill in `docs/project.md`, run `task check`
and make the first commit.

## Templates

| Template | Use for | Stack | E2E | Nix package |
|---|---|---|---|---|
| `go` (default) | CLI, services, tools | Go, cobra, golangci-lint v2 | testscript | yes |
| `tinygo` | microcontroller firmware (default board `pico`) | Go on TinyGo, golangci-lint v2, QEMU | TinyGo tests on an emulated Cortex-M | yes, the `.uf2` |
| `rust` | low level, performance critical | Rust, clap, clippy, cargo-nextest | assert_cmd | yes |
| `dotnet` | Unity and BepInEx mods, tools that need .NET libraries | C# on .NET 10 LTS, System.CommandLine, dotnet format, analyzers | xUnit v3, CLI as subprocess | yes |
| `python` | mock, prototype | uv, ruff, pyright, pytest | pytest on the installed CLI | no, dev shell only |
| `typescript` | mock, prototype | bun, biome, tsc | bun test on the real CLI | no, dev shell only |
| `typescript-web` | website, web app | bun, React, Vite, Bun.serve, biome, tsc | Playwright in Chromium from nixpkgs, against the real server | no, dev shell only |
| `flutter` | Android app | Flutter, Android SDK from nixpkgs | integration_test | no, dev shell only |
| `micropython` | MicroPython boards | older template, not part of the standard | none | no |

`init` options: `MODULE=<go module path>` for Go and TinyGo, `ORG=<reverse domain>` for Flutter.
Flutter names must use `_` instead of `-`. For dotnet, `NAME` is the binary name and the C#
identifier (namespace, project, solution) is derived from it: `demo-tool` becomes `DemoTool`.

## VS Code

`go` and `tinygo` ship a `.vscode/` folder. On the first open, VS Code recommends two
extensions: Go (`golang.go`) and direnv (`mkhl.direnv`). Install both and allow the direnv
prompt once. The direnv extension loads the nix dev shell into VS Code, so the Go extension
uses the `go`, `gopls` and `golangci-lint` from the flake and never downloads its own.
Inlay hints (parameter names, inferred types) are on.

TinyGo needs one more step, because gopls has to see the board's view of Go: TinyGo's own
GOROOT (with the `machine` package), the target's GOOS/GOARCH and its build tags. The
dev shell's `shellHook` runs `tinygo info -json $TINYGO_TARGET` and exports the results as
`TINYGO_GOROOT`, `TINYGO_GOOS`, `TINYGO_GOARCH` and `TINYGO_TAGS`. `.vscode/settings.json`
maps them into `go.toolsEnvVars` with `${env:...}`, so the committed file holds no machine
specific path. Plain `go` in the shell is untouched and still tests on the host. Change the
board in one place: `target` in `flake.nix`. Then reload the direnv environment in VS Code.

Side effects in `tinygo`: lint on save is off (golangci-lint cannot type-check against
TinyGo's GOROOT, `task lint` runs it on host Go instead), and test runs started from the
Go extension use the target environment. Run tests with `task test` and `task e2e`.

## What every template contains

| Path | Purpose |
|---|---|
| `CLAUDE.md` | The standard. Same file in every project, replaced as a whole on updates |
| `docs/project.md` | Project facts: name, stack, layout, language rules. Imported by `CLAUDE.md` |
| `docs/architecture.md`, `docs/decisions/`, `docs/modules/` | Versioned project knowledge |
| `docs/index.md`, `docs/.obsidian/app.json` | docs/ is an Obsidian vault. Marked Mermaid flowcharts become `docs/flows/*.canvas` through `task docs:canvas` ([mermaid-canvas](https://github.com/Nifri2/mermaid-canvas), flake input), checked in `task ci` |
| `tasks/`, `handoffs/` | Task and handoff files for multi-agent work |
| `.claude/agents/` | architect, test-writer, worker, reviewer, scout, each with a fixed model |
| `.claude/skills/` | new-command, add-dependency, release: procedures Claude follows step by step |
| `.claude/settings.json` | Permissions: `task` allowed, secrets unreadable, push asks, force push denied |
| `flake.nix`, `.envrc` | Dev shell with every tool. Nothing is installed globally |
| `Taskfile.yml` | The only command interface: setup, dev, fmt, lint, test, e2e, check, build, ci, changelog |
| `lefthook.yml`, `scripts/check-commit-msg` | Hooks: commit message format, `task check` before every commit |
| `cliff.toml` | git-cliff config for `task changelog` |
| `.github/workflows/ci.yml` | Runs `nix develop -c task ci`, nothing else |
| `.ignore` | Keeps lockfiles and generated files out of `rg` and `fd` results |

Tasks print nothing on success and the full output on failure. To see everything:
`task --output interleaved <name>`.

Every CLI skeleton supports `--json` (result as one JSON document on stdout, errors as
`{"error": "..."}` on stderr) and the e2e tests assert on that form.

## Changing the standard

`common/` is the single source for all files that are identical across templates.

```sh
# edit files in common/, then:
task sync    # copies common/ into every template
task check   # fails if a template differs from common/
```

To update an existing project, run this in its root:

```sh
nix run --refresh github:Nifri2/nix-templates#update
```

It replaces `CLAUDE.md`, `.claude/agents/*.md`, `handoffs/TEMPLATE.md` and `tasks/TEMPLATE.md`
with the versions from `common/` and prints `git status --short`. Local edits to these files
are overwritten. Everything else stays as it is: skills, settings, hooks, extra agent files
and the project specific content in `docs/project.md`. Review the diff, then commit.

Agent models are set in `common/.claude/agents/*.md` (`opus`, `sonnet`, `haiku`). Change the
`model:` line there if you want a different tier for a role.

## Agent teams

`CLAUDE.md` describes two multi-agent modes. Small work uses neither: one subtask, or about
3 files or fewer, is done by the main session without agents. The default mode uses
subagents, each in its own git worktree, and works out of the box. Independent subtasks run
in waves: all test-writers at once, then all workers at once. The lead merges their branches
into one integration branch `task/<id>` in its own checkout, runs `task ci` there once and
has that branch reviewed once. The second mode uses Claude Code agent teams: teammates
share the lead's checkout, message each other directly and do not commit. Agent teams are
experimental and enabled per user, not per project, so `common/.claude/settings.json` does
not set the variable. To enable them, add to `~/.claude/settings.json`:

```json
{
  "env": {
    "CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS": "1"
  }
}
```

If home-manager writes that file, set the same key in its source instead, for example
`programs.claude-code.settings.env.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1";` with the
claude-code module, and let home-manager regenerate the file. Once the variable is set, a
named agent call without `isolation` on the call becomes a teammate, so the subagent flow is
affected too; `CLAUDE.md` says how to keep it.

Team mode is untested in this repo. No task was run with a team, and its rules in `CLAUDE.md`
and in the worker and test-writer definitions come from the Claude Code docs only. The wave
flow of the subagent mode (integration branch, one `task ci` and one review per task) has
not been run end to end in this repo either.

## Test status

Tested from a fresh `nix flake init` for go, rust, python and typescript: `task init`
(including a failed run followed by a second run), `task check`, `task e2e`, both git hooks
(a bad message is rejected, a failing check blocks the commit, also inside an agent worktree)
and `task changelog`. `task ci` ran completely for python and typescript. For each of the
four, a deliberately broken `--json` output made the e2e tests fail.

dotnet was tested on NixOS with the binary cache reachable, against nixos-unstable at commit
`fe13242281a6` (2026-10-15), from a fresh `nix flake init`: `task init NAME=demo-tool`,
`task check`, `task e2e`, `task ci` (its `nix build` runs all five e2e tests in the sandbox),
`task deps` (regenerated `deps.json` through the package's `fetch-deps` script), `task changelog`,
`task dev`, and the binary from `result/bin`. Both hooks: a bad message is rejected, a
formatting violation and a compiler warning each block the commit. A deliberately broken
`--json` output (wrong property names) made exactly the JSON e2e test fail. Versions:
.NET SDK 10.0.401, System.CommandLine 2.0.13, xunit.v3 4.0.2, task 3.53.1, lefthook 2.1.15,
git-cliff 2.14.2. Not tested for dotnet: a second `task init` after a failed first run,
aarch64-linux, and `.github/workflows/ci.yml`.

Not tested, because the environment the templates were built in had no access to the nix
binary cache:

- `nix develop` and `nix build`. All five flakes were only evaluated, against nixos-unstable
  at commit `151fa4e8ddfd` (2026-10-06): dev shells for every template, packages for go and
  rust. The tasks ran with the same tools installed outside of nix, in these versions:

  | Tool | Tested with | In that nixpkgs commit |
  |---|---|---|
  | go | 1.24.7 | 1.26.8 |
  | golangci-lint | 2.5.0 | 2.14.0 |
  | rustc / cargo | 1.97.0 | 1.98 |
  | cargo-nextest | 0.9.148 | 0.9.146 |
  | python | 3.13.16 | 3.14.7 |
  | uv | 0.11.32 | 0.12.22 |
  | ruff | 0.16.8 | 0.16.10 |
  | bun, biome, tsc | 1.4.2, 2.5.15, 7.0.2 | same |
  | task | 3.54.0 | 3.53.1 |
  | lefthook | 2.2.1 | 2.1.15 |
  | git-cliff | 2.14.2 | same |

- go: the Go module proxy was not reachable, so the tests ran with GitHub mirrors of the
  `golang.org/x` modules. `go.sum` is not shipped, `task init` creates it. `task hash` computes
  `vendorHash` the way nixpkgs does (NAR hash of the `go mod vendor` output), but the result
  was never checked against a real `nix build`.
- flutter: nothing was executed. The flake evaluates, including the Android SDK composition.
  `task init` (which runs `flutter create`), the Taskfile, the emulator task and
  `integration_test/app_test.dart` are unverified.
- `.github/workflows/ci.yml` has never run.

The three skills in `.claude/skills/` were written against the current skill format and the
task names of every template, but never exercised in a real project: no command was added,
no dependency installed and no release cut with them.

No `flake.lock` is shipped. The first `nix develop` in a new project creates it: commit it.
To start from the commit the flakes were evaluated against:

```sh
nix flake lock --override-input nixpkgs github:NixOS/nixpkgs/151fa4e8ddfdd8dd25d945ad94ed54a13de9f6e4
```

tinygo was tested on NixOS with the binary cache reachable, against nixos-unstable at commit
`d5cc68339997` (2026-11-13), from a fresh `nix flake init`, with and without `MODULE`:
`task init`, `task check`, `task e2e`, `task ci` (its `nix build` builds `result/<name>.uf2`
and runs both test tiers, host Go and TinyGo on QEMU, in the sandbox), `task size`, both hooks
(a bad message is rejected, a commit with the right format goes through), and a dependency
(`tinygo.org/x/drivers`) added with `go get`, `task hash` and `task ci`: the computed
`vendorHash` matched. A deliberately wrong expected value in `e2e/` failed both `task test` and
`task e2e`. gopls in the TinyGo environment, run from the shell: `gopls check` is clean on
`main.go`, reports `undefined: machine.LEDX` for a typo, and `gopls definition` on
`machine.LED` resolves to `board_pico.go` (GPIO25). The `TINYGO_*` variables are set through
`direnv exec` as well. Versions: TinyGo 0.43.0 on Go 1.27.3 (the flake takes Go from
`pkgs.tinygo.go`, because nixpkgs' default Go 1.26 does not match), gopls 0.24.0,
golangci-lint 2.15.0. Not tested for tinygo: VS Code itself (completion, hover and inlay hints
in the editor), `task flash`, `task monitor` and `task dev` on a real board, targets other than
`pico`, aarch64-linux and `.github/workflows/ci.yml`.

The `.vscode/` folder of `go` was not tested in VS Code either. A fresh `go` project, with and
without `MODULE`, passes `task check` and `task e2e` at the same nixpkgs commit. Without
`MODULE` it failed `task check` before: gofumpt took the dotless module for standard library.
`.golangci.yml` now sets gofumpt's `module-path`.

typescript-web was tested on NixOS with the binary cache reachable, against nixos-unstable at
commit `2786a2a72088` (2026-11-21), from a fresh `nix flake init`: `task init NAME=demo-web`,
`task ci` (unit tests, build, five Playwright tests in headless Chromium from nixpkgs against
the real server on a free port), both hooks (a bad message is rejected, a commit with the right
format goes through and runs the smoke tests), `task changelog` and `task dev` (Vite proxies
`/api` to the server). A deliberately wrong version in `/api/version` failed `task test` and
`task e2e`. A `@playwright/test` version that differs from the browsers in the dev shell stops
`task e2e` with the command that fixes it. Versions: bun 1.4.4, Node.js 24.22.2 (runs the
Playwright runner and the Vite CLI), biome 2.6.8, tsc 7.0.2, Playwright 1.64.1, Vite 8.3.8,
React 19.3.1. Not tested for typescript-web: Firefox and WebKit (left out of the dev shell),
a container image (the template ships no Dockerfile), aarch64-linux and
`.github/workflows/ci.yml`.

First real check on NixOS, per template: `nix flake init`, `nix develop -c task init NAME=<name>`,
then `task ci`.

The update app (`nix run .#update`) was tested from the local checkout on x86_64-linux, in a
go project made from the previous commit: the seven changed files were replaced and are
identical to `common/` (mode 644), a second run changes nothing, an extra agent file and
`docs/project.md` stay untouched, missing `handoffs/` and `tasks/` directories are created
again, an empty directory is refused with exit 1, and a project without git is updated
without the status output. `nix flake check` passes and `nix flake init` still works for go,
rust and typescript-web. Not tested: the `github:` URL (works only after the push to the
default branch) and aarch64-linux.

## Notes

- The previous `go` and `python` templates were replaced. The VS Code helper
  `generate-settings.sh` is gone: the direnv extension gives VS Code the dev shell, see VS Code.
- `nix flake init` lost the executable bit of scripts in testing, so scripts are always called
  as `bash scripts/<name>`.
- The permission rules in `.claude/settings.json` guide Claude Code. They are not a security
  boundary. Protect `main` with a branch protection rule as well.
