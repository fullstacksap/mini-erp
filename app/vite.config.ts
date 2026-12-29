import react from "@vitejs/plugin-react";
import {defineConfig} from "vite";

export default defineConfig({
  base: "./",
  plugins: [react()],
  build: {
    outDir: "../webapp",
    emptyOutDir: true,
    // names without a hash: the built files are in Git, and this keeps their history readable
    rollupOptions: {output: {
      entryFileNames: "app.js", chunkFileNames: "[name].js", assetFileNames: "[name][extname]"}}
  },
  // `npm run dev` beside `npm start` in the repository's root
  server: {proxy: {"/sap": "http://localhost:8099"}}
});
