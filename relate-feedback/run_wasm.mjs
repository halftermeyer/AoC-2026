// node run_wasm.mjs file.cypher [paramsJSON]  -- runs each ;-terminated statement on @relate/relate-wasm
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
const pkg = process.env.RELATE_WASM_PKG || path.join(path.dirname(fileURLToPath(import.meta.url)), "../web/vendor/relate-wasm");
const { initSync, RelateDb } = await import(pathToFileURL(path.join(pkg, "relate.js")));
initSync({ module: fs.readFileSync(path.join(pkg, "relate_bg.wasm")) });
const db = new RelateDb();
const stmts = fs.readFileSync(process.argv[2], "utf8").split(/;[ \t]*$/m).map((s) => s.trim()).filter((s) => s.replace(/\/\/[^\n]*/g, "").trim());
for (const [i, s] of stmts.entries()) {
  const t = performance.now();
  try {
    const env = JSON.parse(db.execute(s, process.argv[3] || "{}"));
    const secs = ((performance.now() - t) / 1000).toFixed(2);
    console.log(`[${i + 1}] ${secs}s`, env.error ? `ERROR ${env.error}` : JSON.stringify(env.rows.slice(0, 3)));
  } catch (e) { console.log(`[${i + 1}] TRAP ${e.message}`); process.exit(1); }
}
