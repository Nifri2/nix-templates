# Project

- Name: projectname
- Purpose: TODO one line
- Stack: Go on TinyGo (firmware), nix flake (dev shell + package that builds the .uf2)
- Board: `target` in flake.nix (default `pico`), exported as TINYGO_TARGET. `tinygo targets` lists all
- Entry point: main.go (TinyGo only, `//go:build tinygo`) -> internal/
- Version: flake.nix (`version = "0.1.0";`)
- Constraints: no CLI, so the CLI contract in CLAUDE.md does not apply and new-command is not used

## Layout
| Path | Content |
|---|---|
| main.go | wires `machine` (pins, clock) into internal/, nothing else |
| internal/<pkg>/ | logic. Never imports `machine`; takes small interfaces (e.g. blink.Pin) instead |
| e2e/ | drives internal/ end to end with fake pins and clock. Host Go in `task test`, TinyGo on QEMU in `task e2e` |
| .vscode/ | gopls in TinyGo mode via the TINYGO_* env vars from the dev shell |

## Language rules
- TinyGo, not full Go: no heavy `reflect`, keep `fmt` and `encoding/json` out of hot paths, check
  flash and RAM with `task size` after adding a dependency or a large feature.
- Hardware access only in main.go or a package that owns one peripheral. Everything else gets interfaces,
  so it runs in both test tiers.
- New behavior: e2e test first (e2e/), see it fail in `task test`, then implement.
- After a go.mod or go.sum change: `task hash` (updates vendorHash in flake.nix). Commit all three files together.
- Format and lint only through `task fmt` and `task lint` (golangci-lint v2 on host Go; main.go is checked by the TinyGo build).
- `task build` is `nix build`: it also runs every test, on host and under QEMU.
