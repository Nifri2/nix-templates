import react from "@vitejs/plugin-react";
import { defineConfig } from "vite";

// `task dev` runs the server on PORT. The Vite dev server forwards API calls to it.
const server = `http://127.0.0.1:${process.env.PORT ?? 8080}`;

export default defineConfig({
  plugins: [react()],
  server: {
    proxy: { "/api": server, "/health": server },
  },
});
