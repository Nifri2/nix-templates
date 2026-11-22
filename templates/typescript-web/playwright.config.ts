// E2E tests run in a real browser against the real server on a free port.
// Start them with `task test` (smoke) or `task e2e` (all), which set E2E_PORT.
import { defineConfig, devices } from "@playwright/test";

const port = Number(process.env.E2E_PORT);
if (!Number.isInteger(port) || port <= 0) {
  throw new Error("E2E_PORT is not set. Run the tests with `task test` or `task e2e`.");
}
const baseURL = `http://127.0.0.1:${port}`;

export default defineConfig({
  testDir: "e2e",
  testMatch: "**/*.e2e.ts",
  // Results stay out of the tree and out of git.
  outputDir: "node_modules/.cache/playwright",
  reporter: "line",
  fullyParallel: true,
  forbidOnly: true,
  retries: 0,
  use: { baseURL },
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
  webServer: {
    command: "bun server/main.ts",
    env: { PORT: String(port) },
    url: `${baseURL}/health`,
    reuseExistingServer: false,
    stderr: "pipe",
  },
});
