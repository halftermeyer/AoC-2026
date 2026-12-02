// Runs Relate (WASM) off the page thread. One fresh in-memory graph per run.
import init, { RelateDb } from "./vendor/relate-wasm/relate.js";
import { isWasmTrap } from "./vendor/relate-wasm/trap.js";

let db = null;
// preview features this engine can turn on: it lists them when asked for an unknown one,
// and the ones it can't open here (e.g. vortex-store, not compiled into the WASM build) are left out
let previews = [];
const ready = init().then(() => {
  db = new RelateDb();
  try { new RelateDb(false, "?"); } catch (e) {
    const names = (String(e?.message ?? e).match(/known features: ([^)]*)\)/) || [])[1]?.split(", ") ?? [];
    previews = names.filter((n) => { try { new RelateDb(false, n).free(); return true; } catch { return false; } });
  }
});

// Keep integers above 2^53 exact (AoC answers can be big).
const parse = (s) =>
  JSON.parse(s, (k, v, ctx) =>
    typeof v === "number" && Number.isInteger(v) && !Number.isSafeInteger(v) && ctx?.source
      ? { $big: ctx.source }
      : v);

self.onmessage = async ({ data: msg }) => {
  await ready;
  if (msg.type === "previews") { self.postMessage({ type: "previews", names: previews }); return; }
  if (msg.type === "run") {
    db?.free();
    try { db = new RelateDb(false, msg.preview || null); }
    catch (err) {
      db = new RelateDb();
      self.postMessage({ type: "fatal", i: -1, error: `preview: ${err?.message ?? err}` });
      return;
    }
    let extra = {};
    if (msg.paramsLiteral) {
      const env = parse(db.execute(`RETURN ${msg.paramsLiteral} AS m`, null));
      if (env.error) {
        self.postMessage({ type: "fatal", i: -1, error: `@params header: ${env.error}` });
        return;
      }
      extra = env.rows[0].m;
    }
    // a parameter the code uses but nobody set is bound to null (same rule as aoc.py)
    const unset = Object.fromEntries(msg.statements.flatMap((s) => [...s.matchAll(/\$([A-Za-z_]\w*)/g)]).map((m) => [m[1], null]));
    const params = JSON.stringify({ ...unset, ...extra, ...msg.params });
    for (let i = 0; i < msg.statements.length; i++) {
      self.postMessage({ type: "start", i });
      let env;
      try {
        env = parse(db.execute(msg.statements[i], params));
      } catch (err) {
        self.postMessage({ type: "fatal", i, error: isWasmTrap(err)
          ? `engine trapped (${err.message}); reload the page to get a fresh engine` : String(err) });
        return;
      }
      self.postMessage({ type: "result", i, env });
      if (env.error && !msg.continueOnError) break;
    }
    self.postMessage({ type: "done" });
  } else if (msg.type === "query" && db) {
    // ad-hoc query on the graph left by the last run (graph view, console)
    try {
      self.postMessage({ type: "queryResult", id: msg.id, env: parse(db.execute(msg.query, msg.params ? JSON.stringify(msg.params) : null)) });
    } catch (err) {
      self.postMessage({ type: "queryResult", id: msg.id, env: { error: String(err), rows: [], columns: [] } });
    }
  }
};
