// Process entry point: reads the config from the environment and starts the server.
import { resolve } from "node:path";
import { createHandler } from "./app.ts";

const port = Number(process.env.PORT ?? 8080);
const staticDir = resolve(process.env.STATIC_DIR ?? resolve(import.meta.dir, "..", "dist"));

const server = Bun.serve({ port, fetch: createHandler({ staticDir }) });
// stdout stays free for results. Logs go to stderr.
console.error(`listening on http://${server.hostname}:${server.port}, serving ${staticDir}`);
