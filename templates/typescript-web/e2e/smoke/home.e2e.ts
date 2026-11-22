// End-to-end smoke tests. Files in e2e/smoke/ run on every commit (`task test`).
import { expect, test } from "@playwright/test";
import pkg from "../../package.json" with { type: "json" };

test("the home page shows the name and the version from the API", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", { level: 1 })).toHaveText(pkg.name);
  await expect(page.getByTestId("version")).toHaveText(`version ${pkg.version}`);
});

test("the health check answers", async ({ request }) => {
  const response = await request.get("/health");
  expect(response.status()).toBe(200);
  expect(await response.json()).toEqual({ status: "ok" });
});
