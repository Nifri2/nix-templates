// Root component. Shows the name and version the server reports.
import { useEffect, useState } from "react";
import { fetchVersion, type Version } from "./api.ts";

export function App() {
  const [version, setVersion] = useState<Version | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    fetchVersion()
      .then(setVersion)
      .catch((cause: unknown) => setError(cause instanceof Error ? cause.message : String(cause)));
  }, []);

  return (
    <main>
      <h1>projectname</h1>
      {version !== null && <p data-testid="version">version {version.version}</p>}
      {error !== null && <p role="alert">{error}</p>}
    </main>
  );
}
