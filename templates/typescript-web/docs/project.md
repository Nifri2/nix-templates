# Project

- Name: projectname
- Purpose: TODO one line
- Stack: TypeScript, React + Vite (frontend), Bun.serve (server), biome + tsc, Playwright, nix dev shell
- Entry points: server/main.ts -> server/app.ts (createHandler). Browser: index.html -> src/main.tsx -> src/App.tsx
- Version: package.json (`version`). server/app.ts imports it and serves it at /api/version.
- Deploy: one container image. `task build` writes dist/, `bun server/main.ts` serves dist/ and the API.
- Config: env only. PORT (default 8080), STATIC_DIR (default ./dist).
- Constraints: none yet

## Layout
| Path | Content |
|---|---|
| server/main.ts | reads the env, starts Bun.serve, nothing else |
| server/app.ts | route table, static files with index.html fallback, JSON errors |
| server/<module>.ts | logic, free of Request and Response |
| src/main.tsx | mounts App, nothing else |
| src/App.tsx | root component |
| src/api.ts | every call to the server. Components never call fetch |
| e2e/smoke/*.e2e.ts | browser tests that run on every commit (`task test`) |
| e2e/full/*.e2e.ts | browser tests that run only in `task e2e` |
| playwright.config.ts | starts the real server on E2E_PORT, which the Taskfile picks |

## Language rules
- HTTP contract, replaces the CLI contract: every /api route answers with one JSON document.
  Errors: `{"error": "<message>"}` with a 4xx or 5xx status. GET /health answers `{"status": "ok"}`.
- New route: write the test in e2e/ first, then the function, then add it to `routes` in server/app.ts.
- Expected failures throw HttpError. Routes never build error responses themselves.
- New page or component: test in e2e/ first. Select by role or `data-testid`, never by CSS class.
- Unit tests are `*.test.ts` next to the code (bun test). Browser tests are `*.e2e.ts` (Playwright). Do not mix the suffixes.
- Dependencies: `bun add <pkg>` (dev: `bun add -d <pkg>`). Commit package.json and bun.lock together.
- NixOS: npm packages that ship prebuilt binaries may not run. biome and tsc come from the dev shell.
  Do not add `typescript` or `@biomejs/biome` to package.json.
- Playwright: the browsers come from nixpkgs (flake.nix), never downloaded. `@playwright/test` in package.json
  is pinned to the exact version of `playwright-driver` in flake.lock ($PLAYWRIGHT_VERSION). After `nix flake update`:
  `bun add -d --exact @playwright/test@$PLAYWRIGHT_VERSION`, then `task e2e`. The task fails if they differ.
