// HTTP handler: JSON API under /api, health check, and the built frontend from staticDir.
import { join, normalize } from "node:path";
import pkg from "../package.json" with { type: "json" };

export type Config = {
  /** Directory with the output of `task build`. */
  staticDir: string;
};

type Route = (request: Request) => Response | Promise<Response>;

/** An expected failure. Becomes {"error": "<message>"} with this status. */
export class HttpError extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
  }
}

// Register API routes here, one entry per route: "<METHOD> <path>".
const routes: Record<string, Route> = {
  "GET /health": () => Response.json({ status: "ok" }),
  "GET /api/version": () => Response.json({ name: pkg.name, version: pkg.version }),
};

function errorResponse(status: number, message: string): Response {
  return Response.json({ error: message }, { status });
}

/** Serves a file below staticDir. Unknown paths get index.html, so client side routes work. */
async function serveStatic(staticDir: string, pathname: string): Promise<Response> {
  let decoded: string;
  try {
    decoded = decodeURIComponent(pathname);
  } catch {
    throw new HttpError(400, "invalid path");
  }
  if (decoded.includes("\0")) {
    throw new HttpError(400, "invalid path");
  }
  // pathname is absolute, so normalize() cannot climb above "/": the file stays below staticDir.
  const file = Bun.file(join(staticDir, normalize(decoded)));
  if (await isFile(file)) {
    return new Response(file);
  }
  const index = Bun.file(join(staticDir, "index.html"));
  if (!(await index.exists())) {
    throw new HttpError(503, "frontend not built, run `task build`");
  }
  return new Response(index);
}

async function isFile(file: Bun.BunFile): Promise<boolean> {
  try {
    return (await file.stat()).isFile();
  } catch {
    return false;
  }
}

export function createHandler(config: Config): (request: Request) => Promise<Response> {
  return async (request) => {
    const { pathname } = new URL(request.url);
    try {
      const route = routes[`${request.method} ${pathname}`];
      if (route !== undefined) {
        return await route(request);
      }
      if (pathname === "/health" || pathname === "/api" || pathname.startsWith("/api/")) {
        throw new HttpError(404, `no route ${request.method} ${pathname}`);
      }
      if (request.method !== "GET" && request.method !== "HEAD") {
        throw new HttpError(405, `method ${request.method} not allowed`);
      }
      return await serveStatic(config.staticDir, pathname);
    } catch (cause) {
      if (cause instanceof HttpError) {
        return errorResponse(cause.status, cause.message);
      }
      console.error(cause);
      return errorResponse(500, "internal error");
    }
  };
}
