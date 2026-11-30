import { build } from "esbuild";
import { fileURLToPath } from "node:url";
const root = new URL("./", import.meta.url);
await build({
  absWorkingDir: fileURLToPath(root), entryPoints: ["worker.mjs","ocsp.mjs"], outdir: "dist", outExtension: {".js":".mjs"},
  bundle: true, platform: "node", format: "esm", target: "es2022", minify: true
});
