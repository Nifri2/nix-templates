// End-to-end tests that run only in the full suite (`task e2e`).
import { expect, test } from "@playwright/test";
import pkg from "../../package.json" with { type: "json" };

test("GET /api/version returns one JSON document", async ({ request }) => {
  const response = await request.get("/api/version");
  expect(response.status()).toBe(200);
  expect(await response.json()).toEqual({ name: pkg.name, version: pkg.version });
});

test("an unknown API route is a JSON error", async ({ request }) => {
  const response = await request.get("/api/does-not-exist");
  expect(response.status()).toBe(404);
  expect(await response.json()).toEqual({ error: "no route GET /api/does-not-exist" });
});

test("a client side route is served by the app", async ({ page }) => {
  await page.goto("/some/page");
  await expect(page.getByRole("heading", { level: 1 })).toHaveText(pkg.name);
});
