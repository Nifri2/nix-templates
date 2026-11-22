// Prints a free TCP port. The Taskfile passes it to Playwright as E2E_PORT,
// so parallel runs (other worktrees, CI) never collide.
import { createServer } from "node:net";

const probe = createServer();
probe.listen(0, "127.0.0.1", () => {
  const address = probe.address();
  if (address === null || typeof address === "string") {
    throw new Error("no port assigned");
  }
  console.log(address.port);
  probe.close();
});
