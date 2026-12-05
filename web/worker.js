// Runs Relate (WASM) off the page thread. One fresh in-memory graph per run.
// The page starts this worker as worker.js?v=<build>&relate=<version>&bundled=<version>.
// - The bundled version (vendor/relate-wasm, built with the page) is loaded with the build key, so a cached
//   engine from an older build is never paired with this one.
// - Any other version comes from the npm package @relate/relate-wasm on jsDelivr (versioned URLs never change).
// (dynamic imports behind `ready`, so onmessage below is set at once and no early message is lost)
const qs = new URLSearchParams(self.location.search);
const bundled = qs.get("bundled");
const version = /^\d+\.\d+\.\d+$/.test(qs.get("relate") ?? "") ? qs.get("relate") : bundled;
const local = !version || version === bundled;
const base = local ? "./vendor/relate-wasm/" : `https://cdn.jsdelivr.net/npm/@relate/relate-wasm@${version}/`;
const v = local ? `?v=${qs.get("v") ?? ""}` : "";
let RelateDb, isWasmTrap;
// before 1.5.0 the constructor has no preview argument (and ignores one): runs asking for previews are refused
let previewArg = true;

let db = null;
// preview features this engine can turn on: it lists them when asked for an unknown one,
// and the ones it can't open here (e.g. vortex-store, not compiled into the WASM build) are left out
let previews = [];
const ready = Promise.all([import(`${base}relate.js${v}`), import(`${base}trap.js${v}`)])
  .then(([engine, trap]) => {
    RelateDb = engine.RelateDb; isWasmTrap = trap.isWasmTrap;
    previewArg = RelateDb.length >= 2;
    return engine.default({ module_or_path: `${base}relate_bg.wasm${v}` });
  })
  .then(() => {
  db = new RelateDb();
  if (!previewArg) return;
  try { new RelateDb(false, "?"); } catch (e) {
    const names = (String(e?.message ?? e).match(/known features: ([^)]*)\)/) || [])[1]?.split(", ") ?? [];
    previews = names.filter((n) => { try { new RelateDb(false, n).free(); return true; } catch { return false; } });
  }
});
ready.catch((e) => self.postMessage({ type: "loadError", error: `could not load Relate ${version}`
  + (local ? "" : " from cdn.jsdelivr.net") + `: ${e?.message ?? e}` }));

// Keep integers above 2^53 exact (AoC answers can be big).
const parse = (s) =>
  JSON.parse(s, (k, v, ctx) =>
    typeof v === "number" && Number.isInteger(v) && !Number.isSafeInteger(v) && ctx?.source
      ? { $big: ctx.source }
      : v);

self.onmessage = async ({ data: msg }) => {
  try { await ready; } catch { return; }  // loadError was posted
  if (msg.type === "previews") { self.postMessage({ type: "previews", names: previews, previewArg }); return; }
  if (msg.type === "run") {
    if (msg.preview && !previewArg) {
      self.postMessage({ type: "fatal", i: -1, error: `this code needs Relate preview features (${msg.preview}): `
        + `Relate ${version} has none in the browser build; pick 1.5.0 or later` });
      return;
    }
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
