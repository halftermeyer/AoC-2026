// Run a day with the browser build of Relate (WASM) under Node, to catch browser-only failures
// (small WASM stack, 500-hop cap) without opening the page. Needs `python3 tools/build_web.py` first.
//   node tools/wasm_run.mjs 2025 9 [-e | -e 2 | -e2] [--variant NAME]
//   RELATE_WASM_PKG=path/to/relate-wasm node tools/wasm_run.mjs ...   (another Relate version)
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), "..");
// the package: $RELATE_WASM_PKG (another version, for a file pinned by // @relate x.y.z), else the bundled one
const pkg = process.env.RELATE_WASM_PKG || path.join(root, "web/vendor/relate-wasm");
const pkgVersion = JSON.parse(fs.readFileSync(path.join(pkg, "package.json"), "utf8")).version;
const { initSync, RelateDb } = await import(pathToFileURL(path.join(pkg, "relate.js")));
initSync({ module: fs.readFileSync(path.join(pkg, "relate_bg.wasm")) });

const argv = process.argv.slice(2);
const vi = argv.indexOf("--variant");
const variant = vi >= 0 ? argv.splice(vi, 2)[1] : null;
const [year, day, flag, next] = argv;
const dd = String(day).padStart(2, "0");
// -e, -e2, "-e 2" or -e 2 (the aoc.py spelling)
const exN = flag === "-e" ? (/^\d+$/.test(next ?? "") ? Number(next) : 1) : flag?.startsWith("-e") ? Number(flag.slice(2).trim()) : 0;
const example = exN > 0;
const src = fs.readFileSync(path.join(root, `solutions/${year}/day${dd}${variant ? "." + variant : ""}.cypher`), "utf8");
const data = fs.readFileSync(path.join(root, example ? `solutions/${year}/examples/day${dd}${exN > 1 ? `-${exN}` : ""}.txt` : `inputs/${year}/day${dd}.txt`), "utf8").replace(/\n+$/, "");
const stmts = src.split(/;[ \t]*$/m).map((s) => s.trim()).filter((s) => s.replace(/\/\/[^\n]*/g, "").trim());
const need = (src.match(/^\/\/\s*@relate\s+(\d+\.\d+\.\d+)\s*$/m) || [])[1];
if (need && need !== pkgVersion) { console.log(`needs Relate ${need} (this package: ${pkgVersion}); set RELATE_WASM_PKG`); process.exit(2); }
const preview = (src.match(/^\/\/\s*@preview\s+([\w,\s-]+?)\s*$/m) || [])[1]?.split(",").map((s) => s.trim()).filter(Boolean).join(",") || null;
const db = new RelateDb(false, preview);
const lit = (src.match(new RegExp(`^//\\s*@${example ? (exN > 1 ? `example${exN}-params` : "example-params") : "params"}\\s+(\\{.*\\})\\s*$`, "m")) || [])[1];
const extra = lit ? JSON.parse(db.execute(`RETURN ${lit} AS m`, null)).rows[0].m : {};
// a parameter the code uses but nobody set is bound to null (same rule as aoc.py and the page)
const unset = Object.fromEntries([...src.matchAll(/\$([A-Za-z_]\w*)/g)].map((m) => [m[1], null]));
const params = JSON.stringify({ ...unset, ...extra, data });
for (const [i, s] of stmts.entries()) {
  const t = performance.now();
  let env;
  try { env = JSON.parse(db.execute(s, params)); } catch (e) { console.log(`[${i + 1}] TRAP ${e.message}`); process.exit(1); }
  const secs = ((performance.now() - t) / 1000).toFixed(2);
  if (env.error) { console.log(`[${i + 1}] ${secs}s ERROR ${env.error}`); process.exit(1); }
  console.log(`[${i + 1}] ${secs}s ${JSON.stringify(env.rows.slice(0, 1))}`);
}
