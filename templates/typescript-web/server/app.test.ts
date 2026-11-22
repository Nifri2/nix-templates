// Unit tests for the handler: cases that are cheaper here than in a browser.
import { expect, test } from "bun:test";
import { mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createHandler } from "./app.ts";

/** A handler over <tmp>/static with an index.html, and a file next to that directory. */
function handlerWithIndex(): (request: Request) => Promise<Response> {
  const parent = mkdtempSync(join(tmpdir(), "app-test-"));
  const staticDir = join(parent, "static");
  mkdirSync(join(staticDir, "assets"), { recursive: true });
  writeFileSync(join(staticDir, "index.html"), "<title>index</title>");
  writeFileSync(join(parent, "secret.txt"), "secret");
  return createHandler({ staticDir });
}

test("an unknown page falls back to index.html", async () => {
  const response = await handlerWithIndex()(new Request("http://localhost/some/page"));
  expect(response.status).toBe(200);
  expect(await response.text()).toBe("<title>index</title>");
});

test("a directory falls back to index.html", async () => {
  const response = await handlerWithIndex()(new Request("http://localhost/assets"));
  expect(response.status).toBe(200);
  expect(await response.text()).toBe("<title>index</title>");
});

test("encoded dot segments do not leave the static directory", async () => {
  const response = await handlerWithIndex()(new Request("http://localhost/..%2fsecret.txt"));
  expect(await response.text()).toBe("<title>index</title>");
});

test("a malformed path is rejected", async () => {
  const response = await handlerWithIndex()(new Request("http://localhost/%E0%A4%A"));
  expect(response.status).toBe(400);
  expect(await response.json()).toEqual({ error: "invalid path" });
});

test("a missing build is reported as 503", async () => {
  const handler = createHandler({ staticDir: mkdtempSync(join(tmpdir(), "empty-")) });
  const response = await handler(new Request("http://localhost/"));
  expect(response.status).toBe(503);
});
