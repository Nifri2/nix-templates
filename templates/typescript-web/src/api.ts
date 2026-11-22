// Calls to the server. Components never call fetch themselves.

export type Version = { name: string; version: string };

/** Reads a JSON response. A non-2xx answer becomes an Error with the server's message. */
async function getJson<T>(path: string): Promise<T> {
  const response = await fetch(path, { headers: { accept: "application/json" } });
  const body: unknown = await response.json();
  if (!response.ok) {
    const message =
      typeof body === "object" && body !== null && "error" in body
        ? String(body.error)
        : `request failed with status ${response.status}`;
    throw new Error(message);
  }
  return body as T;
}

export function fetchVersion(): Promise<Version> {
  return getJson<Version>("/api/version");
}
