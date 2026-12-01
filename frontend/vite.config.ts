import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// In development, forward API calls to the Rails server so we don't need CORS.
export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      "/api": "http://localhost:3000",
      "/graphql": "http://localhost:3000",
    },
  },
});
