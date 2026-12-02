// Relate WASM adapter (same protocol as native.py): JSON job on stdin, JSON results on stdout.
// The package: $RELATE_WASM_PKG, else corpus/engines/relate-wasm (fetch_wasm.py), else web/vendor/relate-wasm.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const pkg = process.env.RELATE_WASM_PKG
  || [path.join(here, "relate-wasm"), path.join(here, "../../web/vendor/relate-wasm")].find((p) => fs.existsSync(p));
const { initSync, RelateDb } = await import(pathToFileURL(path.join(pkg, "relate.js")));
initSync({ module: fs.readFileSync(path.join(pkg, "relate_bg.wasm")) });

const job = JSON.parse(fs.readFileSync(0, "utf8"));
const db = new RelateDb(false, job.preview || null);
const results = [];
for (const stmt of job.statements) {
  const t = performance.now();
  let res;
  try {
    const env = JSON.parse(db.execute(stmt, JSON.stringify(job.params || {})));
    res = env.error ? { error: String(env.error) } : { rows: env.rows };
  } catch (e) {
    res = { error: `TRAP: ${e.message}` }; // a WebAssembly trap (stack overflow, unreachable)
  }
  res.secs = Math.round(performance.now() - t) / 1000;
  results.push(res);
  if (res.error) break;
}
process.stdout.write(JSON.stringify({ results }));
