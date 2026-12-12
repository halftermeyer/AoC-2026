import { highlight, attach } from "./cypher-hl.js";
const $ = (id) => document.getElementById(id);
for (const id of ["code", "params", "q"]) attach($(id));
const store = {
  get(k) { try { return localStorage.getItem(k); } catch { return null; } },
  set(k, v) { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, v); } catch {} },
};

// no-cache: revalidate data.json on every load (it carries the build id that keys the worker below)
const data = await (await fetch("data.json", { cache: "no-cache" })).json();
// Relate version: the bundled one (data.relate), or any version of @relate/relate-wasm published on npm (the
// worker loads those from jsDelivr). Chosen from the picker, kept in the link (#2026/5?relate=1.3.0) and remembered.
const SEMVER = /^\d+\.\d+\.\d+$/;
const hashParts = () => {
  const [path, q] = location.hash.slice(1).split("?");
  return [path.split("/"), new URLSearchParams(q || "")];
};
let relateVer = [hashParts()[1].get("relate"), store.get("aoc:relate"), data.relate].find((x) => SEMVER.test(x ?? ""));
const byVersion = (x, y) => y.split(".").map(Number).reduce((c, n, i) => c || n - x.split(".").map(Number)[i], 0);
function renderVersions(list) {
  $("ver").innerHTML = [...new Set([...list, data.relate, relateVer])].sort(byVersion)
    .map((x) => `<option value="${x}">v${x}${x === data.relate ? " (bundled)" : ""}</option>`).join("");
  $("ver").value = relateVer;
}
renderVersions([]);
fetch("https://registry.npmjs.org/@relate/relate-wasm").then((r) => r.json())
  // 0.x was a placeholder package, not an engine
  .then((j) => renderVersions(Object.keys(j.versions ?? {}).filter((x) => SEMVER.test(x) && +x.split(".")[0] >= 1)))
  .catch(() => {});
function setRelate(x) {
  if (!SEMVER.test(x ?? "") || x === relateVer) return;
  relateVer = x; $("ver").value = x;
  store.set("aoc:relate", x === data.relate ? null : x);
  if (cur) setHash();
  setStatus(`loading Relate ${x}…`);
  startWorker();
  markNeeds();
}
$("ver").onchange = () => setRelate($("ver").value);
// every Advent of Code year (2015 on): 25 days a year until 2024, 12 from 2025
const FIRST_YEAR = 2015;
const solvedYears = [...new Set(data.days.map((d) => d.year))].sort((a, b) => b - a);
const lastYear = Math.max(solvedYears[0] ?? FIRST_YEAR, new Date().getFullYear() - (new Date().getMonth() < 11 ? 1 : 0));
const years = Array.from({ length: lastYear - FIRST_YEAR + 1 }, (_, k) => lastYear - k);
const daysIn = (y) => (y >= 2025 ? 12 : 25);
const solvedCount = (y) => data.days.filter((d) => d.year === y).length;
$("year").innerHTML = years.map((y) => `<option value="${y}">${y}${solvedCount(y) ? ` · ${solvedCount(y)} solved` : ""}</option>`).join("");
const validDay = (y, d) => Number.isInteger(y) && Number.isInteger(d) && y >= FIRST_YEAR && y <= lastYear && d >= 1 && d <= daysIn(y);

// a day with no solution yet opens as a workbench: a starter query, your example and your input,
// all kept in this browser
const workbenches = new Map();
const starter = (y, d) => `// Advent of Code ${y} - Day ${d}: no solution here yet, this is your workbench.
// https://adventofcode.com/${y}/day/${d}
// Your edits, your example and your input stay in this browser.
// $data = the input. Statements end with ';' at end of line. Name the answer columns part1 / part2.

CYPHER 25
LET lines = [l IN split($data, '\\n') WHERE l <> '']
RETURN size(lines) AS part1;
`;
function dayEntry(y, d) {
  const solved = data.days.find((x) => x.year === y && x.day === d);
  if (solved) return solved;
  const k = `${y}/${d}`;
  if (!workbenches.has(k)) workbenches.set(k, { year: y, day: d, code: starter(y, d), example: "", example2: null, variants: [], workbench: true });
  return workbenches.get(k);
}

let cur = null;          // current {year, day, code, example}
let source = "example";  // or "mine"
let worker = null, running = false, engineReady = false;
let runStmts = [], runParams = null;
// exploratory mode: shows the day's variants (dayNN.<name>.cypher) and runs with every Relate preview on
let explore = store.get("aoc:explore") === "1";
let variant = null;      // null = the main solution
let allPreviews = [];    // the preview features the engine can turn on (asked from the worker)

// ---------- Cypher script helpers (same rules as aoc.py) ----------
const splitStatements = (src) =>
  src.split(/;[ \t]*$/m).map((s) => s.trim()).filter((s) => s.replace(/\/\/[^\n]*/g, "").trim());
const headerParams = (src, key) => (src.match(new RegExp(`^//\\s*@${key}\\s+(\\{.*\\})\\s*$`, "m")) || [])[1] || null;
const headerPreview = (src) => ((src.match(/^\/\/\s*@preview\s+([\w,\s-]+?)\s*$/m) || [])[1] || "")
  .split(",").map((s) => s.trim()).filter(Boolean);
const firstLine = (s) => s.replace(/^(\s*\/\/[^\n]*\n)+/, "").split("\n").find((l) => l.trim()) || s;

// ---------- values ----------
function fmt(v) {
  if (v === null || v === undefined) return "null";
  if (typeof v === "object") {
    if (v.$big) return v.$big;
    if (v.kind === "node") return `(${v.labels.map((l) => ":" + l).join("")} ${fmtProps(v.properties)})`;
    if (v.kind === "relationship") return `[:${v.type} ${fmtProps(v.properties)}]`;
    if (Array.isArray(v)) return "[" + v.map(fmt).join(", ") + "]";
    return "{" + Object.entries(v).map(([k, x]) => `${k}: ${fmt(x)}`).join(", ") + "}";
  }
  return typeof v === "string" ? JSON.stringify(v) : String(v);
}
const fmtProps = (p) => (Object.keys(p || {}).length ? fmt(p) : "");
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

function table(env, max = 25) {
  if (!env.columns?.length) return "";
  const rows = env.rows.slice(0, max);
  return `<table><thead><tr>${env.columns.map((c) => `<th>${esc(c)}</th>`).join("")}</tr></thead><tbody>` +
    rows.map((r) => `<tr>${env.columns.map((c) => `<td title="${esc(fmt(r[c]))}">${esc(fmt(r[c]))}</td>`).join("")}</tr>`).join("") +
    `</tbody></table>${env.rows.length > max ? `<div class="stats">… ${env.rows.length - max} more rows</div>` : ""}`;
}

// ---------- worker ----------
function startWorker() {
  worker?.terminate();
  engineReady = false;
  worker = new Worker(`worker.js?v=${data.build ?? ""}&relate=${relateVer}&bundled=${data.relate}`, { type: "module" });
  worker.onmessage = onWorker;
  worker.onerror = (e) => setStatus(`engine error (Relate ${relateVer}): ` + (e.message || "failed to load"), true);
  // warm-up: the first message waits on WASM init
  pending.set(0, () => { engineReady = true; if (/^loading|^engine/.test($("status").textContent)) setStatus("ready"); });
  worker.postMessage({ type: "query", id: 0, query: "RETURN 1" });
  worker.postMessage({ type: "previews" });
}
const pending = new Map();
let qid = 1;
const query = (q, params) => new Promise((res) => { const id = qid++; pending.set(id, res); worker.postMessage({ type: "query", id, query: q, params }); });

let t0 = 0, runPreview = [];
function onWorker({ data: m }) {
  if (m.type === "previews") { allPreviews = m.names; return; }
  if (m.type === "loadError") { engineReady = false; setStatus(m.error, true); return; }
  if (m.type === "queryResult") { const cb = pending.get(m.id); pending.delete(m.id); cb?.(m.env); return; }
  if (m.type === "start") { markStmt(m.i, "run"); setStatus(`running statement ${m.i + 1}/${runStmts.length}…`); return; }
  if (m.type === "result") { showResult(m.i, m.env); return; }
  if (m.type === "fatal") {
    if (m.i >= 0) { markStmt(m.i, "err"); stmtBody(m.i).innerHTML += `<div class="err">${esc(m.error)}</div>`; }
    else $("steps").insertAdjacentHTML("afterbegin", `<div class="err">${esc(m.error)}</div>`);
    finish(m.error, true);
    if (m.i >= 0) startWorker();
    return;
  }
  if (m.type === "done") finish();
}

function setStatus(s, bad) { $("status").textContent = s; $("status").style.color = bad ? "var(--err)" : ""; }

// ---------- run ----------
function run() {
  if (running || !engineReady) return;
  const code = $("code").value;
  runStmts = splitStatements(code);
  runParams = { data: $("input").value.replace(/\n+$/, "") };
  const lit = $("params").value.trim() || null;
  $("steps").innerHTML = runStmts.map((s, i) => `
    <details class="stmt" id="s${i}"><summary><span class="dot"></span><span class="n">#${i + 1}</span>
      <span class="head">${highlight(firstLine(s))}</span><span class="t"></span></summary>
      <div class="body"><pre>${highlight(s)}</pre><div class="out"></div></div></details>`).join("");
  setAnswer("p1", null); setAnswer("p2", null);
  running = true; $("run").disabled = true; $("stop").disabled = false; t0 = performance.now();
  graphDirty = true;
  // previews: the ones the code asks for (// @preview a,b), plus all of them in exploratory mode
  runPreview = [...new Set([...headerPreview(code), ...(explore ? allPreviews : [])])];
  worker.postMessage({ type: "run", statements: runStmts, params: runParams, paramsLiteral: lit, continueOnError: false,
                       preview: runPreview.join(",") });
}
function finish(err, bad) {
  running = false; $("run").disabled = false; $("stop").disabled = true;
  const secs = ((performance.now() - t0) / 1000).toFixed(2);
  const pv = runPreview.length ? ` · previews: ${explore ? "all" : runPreview.join(", ")}` : "";
  const rv = relateVer !== data.relate ? ` · Relate ${relateVer}` : "";
  setStatus(err ? `stopped: ${err}`.slice(0, 160) : `done in ${secs}s${pv}${rv}`, bad);
  if (!$("graphTab").hidden) drawGraph();
}
const stmtEl = (i) => $("s" + i);
const stmtBody = (i) => stmtEl(i).querySelector(".out");
function markStmt(i, cls) { stmtEl(i).querySelector(".dot").className = "dot " + cls; }
function showResult(i, env) {
  markStmt(i, env.error ? "err" : "ok");
  stmtEl(i).querySelector(".t").textContent = env.elapsed_ms != null ? `${env.elapsed_ms.toFixed(1)} ms · ${env.rows?.length ?? 0} rows` : "";
  const st = Object.entries(env.stats || {}).filter(([, v]) => v).map(([k, v]) => `${k.replace(/_/g, " ")}: ${v}`).join(" · ");
  stmtBody(i).innerHTML = env.error ? `<div class="err">${esc(env.error)}</div>` : table(env) + (st ? `<div class="stats">${esc(st)}</div>` : "");
  if (env.error) stmtEl(i).open = true;
  const r = env.rows?.[0] || {};
  if ("part1" in r) setAnswer("p1", r.part1, true);
  if ("part2" in r) setAnswer("p2", r.part2, true);
}
// returned = the column exists: a null answer shows "null" (the query could not decide), not "—" (no answer yet)
function setAnswer(id, v, returned = false) {
  $(id).textContent = v != null ? fmt(v) : returned ? "null" : "—";
  $(id).title = v == null && returned ? "the query returned null for this part: see the comments at the top of the code" : "";
  $(id).classList.toggle("empty", v == null);
}

// ---------- navigation ----------
function key(kind) { return `aoc:${kind}:${cur.year}:${cur.day}`; }
// code edits are kept per variant
const ckey = (kind) => key(variant ? `${kind}@${variant}` : kind);
const baseCode = () => (variant && cur.variants?.find((v) => v.name === variant)?.code) || cur.code;
function select(year, day, v = null) {
  if (!validDay(year, day)) { year = solvedYears[0] ?? lastYear; day = 1; }
  cur = dayEntry(year, day);
  $("year").value = cur.year;
  const have = new Set(data.days.filter((d) => d.year === cur.year).map((d) => d.day));
  $("days").innerHTML = Array.from({ length: daysIn(cur.year) }, (_, k) => k + 1).map((d) =>
    `<button class="day${have.has(d) ? "" : " todo"}" data-day="${d}" aria-current="${d === cur.day}"
      aria-label="Day ${d}${have.has(d) ? "" : " (workbench)"}"
      title="${have.has(d) ? "solved" : "no solution yet: open the workbench"}">${d}</button>`).join(" ");
  $("title").textContent = `${cur.year} · Day ${cur.day}${cur.workbench ? " · workbench" : ""}`;
  $("aoc").href = `https://adventofcode.com/${cur.year}/day/${cur.day}`;
  variant = explore && cur.variants?.some((x) => x.name === v) ? v : null;
  renderVariants();
  loadCode();
  $("srcEx2").hidden = cur.example2 == null;
  setSource("example");
  $("steps").innerHTML = ""; setAnswer("p1", null); setAnswer("p2", null);
  setHash();
  graphDirty = true;
  pk.sets = []; pk.cur = [];
  if (cur.workbench) setStatus(`no solution for ${cur.year} day ${cur.day} yet: write yours here (paste the example, then your input)`);
}
function setSource(s) {
  if (cur && source === "mine") store.set(key("input"), $("input").value);
  source = s;
  $("srcEx").setAttribute("aria-pressed", s === "example");
  $("srcEx2").setAttribute("aria-pressed", s === "example2");
  $("srcMine").setAttribute("aria-pressed", s === "mine");
  $("input").value = s === "example" ? (cur.workbench ? store.get(key("example")) ?? "" : cur.example)
    : s === "example2" ? cur.example2 ?? "" : store.get(key("input")) ?? "";
  $("input").placeholder = s === "mine" ? "Paste your puzzle input here"
    : cur.workbench ? "Paste the puzzle's example here" : "";
  $("params").value = store.get(key("params:" + s)) ?? defaultParams();
  graphDirty = true; pk.sets = []; pk.cur = [];
}
// defaults come from the day's header: // @example-params, // @example2-params and // @params {...}
const HEADER_KEY = { example: "example-params", example2: "example2-params", mine: "params" };
const defaultParams = () => headerParams($("code").value, HEADER_KEY[source]) || "";

$("year").onchange = () => {
  const y = +$("year").value;
  const solved = data.days.filter((d) => d.year === y).map((d) => d.day);
  select(y, solved.length ? Math.min(...solved) : 1);  // the first solved day, else a day 1 workbench
};
$("days").onclick = (e) => { const d = e.target.closest("[data-day]"); if (d) select(cur.year, +d.dataset.day); };
$("srcEx").onclick = () => setSource("example");
$("srcEx2").onclick = () => setSource("example2");
$("srcMine").onclick = () => setSource("mine");
$("input").oninput = () => {
  if (source === "mine") store.set(key("input"), $("input").value);
  else if (source === "example" && cur.workbench) store.set(key("example"), $("input").value || null);
};
$("code").oninput = () => {
  const edited = $("code").value !== baseCode();
  store.set(ckey("code"), edited ? $("code").value : null);
  store.set(ckey("code:base"), edited ? baseCode() : null);  // the published code this edit started from
  markStale();
};
$("reset").onclick = () => { store.set(ckey("code"), null); store.set(ckey("code:base"), null); $("code").value = baseCode(); markStale(); };
function loadCode() { $("code").value = store.get(ckey("code")) ?? baseCode(); markStale(); markNeeds(); }
// a file that only runs on one Relate version says so (// @relate 1.5.0: its previews are gone in later versions)
const headerRelate = (src) => (src.match(/^\/\/\s*@relate\s+(\d+\.\d+\.\d+)\s*$/m) || [])[1] || null;
function markNeeds() {
  const need = headerRelate($("code").value);
  $("needs").hidden = !need || need === relateVer;
  if (need && need !== relateVer)
    $("needs").innerHTML = `needs Relate ${esc(need)}: <a href="#" id="needsGo">switch to it</a>`;
}
$("needs").onclick = (e) => { if (e.target.id === "needsGo") { e.preventDefault(); setRelate(headerRelate($("code").value)); } };
// your saved edit wins over the published code: say so when the published code changed since
function markStale() {
  const stale = store.get(ckey("code")) != null && store.get(ckey("code:base")) !== baseCode();
  $("stale").hidden = !stale;
  $("reset").classList.toggle("hot", stale);
}
$("params").oninput = () => store.set(key("params:" + source), $("params").value === defaultParams() ? null : $("params").value);
$("resetParams").onclick = () => { store.set(key("params:" + source), null); $("params").value = defaultParams(); };
$("run").onclick = run;
$("stop").onclick = () => { startWorker(); finish("cancelled", true); };
$("code").onkeydown = $("input").onkeydown = $("params").onkeydown = (e) => { if ((e.metaKey || e.ctrlKey) && e.key === "Enter") { e.preventDefault(); run(); } };

document.querySelector(".tabs").onclick = (e) => {
  const b = e.target.closest("[data-tab]"); if (!b) return;
  for (const t of document.querySelectorAll("[data-tab]")) {
    t.setAttribute("aria-selected", t === b); $(t.dataset.tab).hidden = t !== b;
  }
  if (b.dataset.tab === "graphTab") drawGraph();
};

// ---------- console ----------
$("qrun").onclick = async () => {
  if (running) return;
  const env = await query($("q").value, runParams || {});
  $("qout").innerHTML = env.error ? `<div class="err">${esc(env.error)}</div>` : table(env, 200);
};
$("q").onkeydown = (e) => { if ((e.metaKey || e.ctrlKey) && e.key === "Enter") { e.preventDefault(); $("qrun").click(); } };

// ---------- graph ----------
let graphDirty = true, sim = null;
const MAXN = 1500;
// a node's colour comes from its most specific label (labels come back in no guaranteed order)
const PRIORITY = ["Stopover", "Waist", "OnPath"];
const mainLabel = (n) => PRIORITY.find((l) => n.labels.includes(l)) || n.labels[n.labels.length - 1] || "";
async function drawGraph() {
  if (!graphDirty || running || !window.d3) return;
  graphDirty = false;
  const svg = d3.select("#graph"); svg.selectAll("*").remove(); sim?.stop();
  const ne = await query(`MATCH (n) RETURN n LIMIT ${MAXN}`);
  const total = (await query("MATCH (n) RETURN count(n) AS c")).rows?.[0]?.c ?? 0;
  if (ne.error || !ne.rows.length) {
    $("picker").hidden = true;
    $("graphInfo").textContent = ne.error || (runStmts.length ? "The run left no nodes in the graph."
      : "No graph yet: press ▶ Run. (Day 11 runs without stopovers too: pick them here afterwards.)");
    return;
  }
  const ids = ne.rows.map((r) => r.n.id);
  const re = await query("MATCH (a)-[r]->(b) WHERE id(a) IN $ids AND id(b) IN $ids RETURN r LIMIT 3000", { ids });
  const nodes = ne.rows.map((r) => ({ ...r.n }));
  const byId = new Map(nodes.map((n) => [n.id, n]));
  const links = (re.rows || []).map((r) => ({ ...r.r, source: byId.get(r.r.start_node), target: byId.get(r.r.end_node) }));
  // Layered layout when the run gave nodes a numeric `layer` property (e.g. 2025 day 11).
  const layered = nodes.some((n) => typeof n.properties?.layer === "number");
  const maxLayer = layered ? Math.max(...nodes.map((n) => n.properties.layer ?? 0)) : 0;
  $("graphInfo").textContent = `${nodes.length}${total > nodes.length ? ` of ${total}` : ""} nodes, ${links.length} relationships` +
    (layered ? `, one column per layer 0…${maxLayer}. Hover a node for its properties and edges, scroll to zoom.`
             : ". Hover for properties, drag to move, scroll to zoom.");

  const el = $("graph"), W = el.clientWidth, H = el.clientHeight;
  const labels = [...new Set(nodes.map(mainLabel))];
  const palette = { Stopover: "#e0a100", Waist: "#0a84c6", OnPath: "#8a94a0" };
  const others = ["#0a84c6", "#d9822b", "#3aa65a", "#c2417a", "#7a5fd1", "#8a8f2a", "#2a9d9a", "#b45b3e"];
  const color = (l) => palette[l] || others[labels.filter((x) => !palette[x]).indexOf(l) % others.length];
  const types = [...new Set(links.map((l) => l.type))];
  const linkColor = (t) => (types.indexOf(t) === 0 ? "var(--muted)" : others[(types.indexOf(t) + 1) % others.length]);
  const g = svg.append("g");
  svg.call(d3.zoom().scaleExtent([0.1, 8]).on("zoom", (e) => g.attr("transform", e.transform)));
  const pad = 40, top = 34, bottom = H - 46;
  const layerOf = (n) => n.properties?.layer ?? -1;
  const xOf = (n) => pad + (layerOf(n) + 1) / (maxLayer + 1) * (W - 2 * pad);
  if (layered) {
    // fixed positions: one column per layer; inside a column, order devices by the mean height
    // of their predecessors (fewer crossings), spread evenly
    const cols = d3.group(nodes, layerOf);
    const preds = d3.group(links.filter((l) => layerOf(l.source) < layerOf(l.target)), (l) => l.target.id);
    for (const L of [...cols.keys()].sort((a, b) => a - b)) {
      const col = cols.get(L);
      for (const n of col) {
        const ps = preds.get(n.id) || [];
        n.bary = ps.length ? d3.mean(ps, (l) => l.source.y) : 0;
      }
      col.sort((a, b) => a.bary - b.bary || String(a.properties?.id).localeCompare(String(b.properties?.id)));
      col.forEach((n, i) => { n.x = xOf(n); n.y = top + (i + 1) / (col.length + 1) * (bottom - top); });
    }
    // column bands: shaded = waist (no edge jumps over it), gold outline = holds one of your stopovers
    const colW = (W - 2 * pad) / (maxLayer + 1);
    const band = g.append("g");
    for (const [L, col] of cols) {
      if (L < 0) continue;
      const waist = col.every((n) => n.labels.includes("Waist"));
      const stop = col.some((n) => n.labels.includes("Stopover"));
      band.append("rect").attr("x", xOf(col[0]) - colW * 0.42).attr("width", colW * 0.84)
        .attr("y", top - 6).attr("height", bottom - top + 12).attr("rx", 4)
        .attr("fill", waist ? palette.Waist : "none").attr("fill-opacity", 0.1)
        .attr("stroke", stop ? palette.Stopover : "none").attr("stroke-width", 1.5);
      band.append("text").attr("x", xOf(col[0])).attr("y", bottom + 20).attr("text-anchor", "middle")
        .attr("font-size", 9).attr("fill", "var(--muted)").text(L);
      band.append("text").attr("x", xOf(col[0])).attr("y", bottom + 32).attr("text-anchor", "middle")
        .attr("font-size", 9).attr("fill", waist ? palette.Waist : "var(--muted)").text(col.length);
    }
    svg.append("text").attr("x", W - 12).attr("y", 18).attr("text-anchor", "end").attr("font-size", 10)
      .attr("fill", "var(--muted)").text("layer / width · shaded = waist · gold = your stopovers");
  }
  const faint = layered ? 0.07 : 0.45;
  const link = g.append("g")
    .selectAll("line").data(links).join("line").attr("stroke-width", (d) => (types.indexOf(d.type) === 0 ? 1 : 2))
    .attr("stroke-opacity", (d) => (types.indexOf(d.type) === 0 ? faint : 0.8))
    .attr("stroke", (d) => linkColor(d.type)).attr("stroke-dasharray", (d) => (types.indexOf(d.type) === 0 ? null : "4 3"));
  link.append("title").text((d) => `:${d.type} ${fmtProps(d.properties)}`);
  const r = nodes.length > 300 ? 3.5 : 6;
  const node = g.append("g").selectAll("circle").data(nodes).join("circle")
    .attr("r", (d) => (mainLabel(d) === "Stopover" ? r * 1.8 : r)).attr("fill", (d) => color(mainLabel(d)))
    .attr("stroke", "var(--panel)").attr("stroke-width", 1);
  if (!layered) node.call(d3.drag()
    .on("start", (e, d) => { if (!e.active) sim.alphaTarget(0.3).restart(); d.fx = d.x; d.fy = d.y; })
    .on("drag", (e, d) => { d.fx = e.x; d.fy = e.y; })
    .on("end", (e, d) => { if (!e.active) sim.alphaTarget(0); d.fx = d.fy = null; }));
  node.append("title").text((d) => fmt(d));
  node.on("mouseenter", (_, d) => {
    $("graphInfo").textContent = fmt(d);
    link.attr("stroke-opacity", (l) => (l.source === d || l.target === d ? 0.9 : types.indexOf(l.type) === 0 ? faint : 0.8))
      .attr("stroke", (l) => (l.source === d || l.target === d ? "var(--accent)" : linkColor(l.type)));
  });
  // legend
  const legend = svg.append("g").attr("transform", "translate(12,16)").attr("font-size", 11).attr("fill", "var(--muted)");
  labels.forEach((l, i) => {
    const row = legend.append("g").attr("transform", `translate(0,${i * 16})`);
    row.append("circle").attr("r", 5).attr("fill", color(l));
    row.append("text").attr("x", 10).attr("dy", "0.35em").text(l || "(no label)");
  });
  const place = () => {
    link.attr("x1", (d) => d.source.x).attr("y1", (d) => d.source.y).attr("x2", (d) => d.target.x).attr("y2", (d) => d.target.y);
    node.attr("cx", (d) => d.x).attr("cy", (d) => d.y);
  };
  if (layered) { place(); setupPicker(nodes, links, node); return; }
  $("picker").hidden = true;
  if (/\$stopovers/.test($("code").value))
    $("graphInfo").textContent += " No layers here (this input has no svr), so no stopover picker: use Example 2 or your input.";
  sim = d3.forceSimulation(nodes)
    .force("link", d3.forceLink(links).distance(nodes.length > 300 ? 14 : 30))
    .force("charge", d3.forceManyBody().strength(nodes.length > 300 ? -12 : -40))
    .force("x", d3.forceX(W / 2).strength(0.04)).force("y", d3.forceY(H / 2).strength(0.04))
    .force("center", d3.forceCenter(W / 2, H / 2))
    .on("tick", place);
}

// ---------- stopover picker ----------
// Shown on a layered graph when the day takes a `stopovers` parameter (2025 day 11).
// Click devices to fill the current set, Next to close it. Each closed set is checked on the spot:
// "unavoidable" = no svr -> out path avoids it (a walk over the edges already on the page,
// nothing is sent to the database). "Use & run" writes the sets into Parameters and reruns the
// day, so part 2 itself is still computed in Cypher.
const CHECKPOINTS = ["fft", "dac"]; // part 2 only counts paths through these, cut or not
const pk = { sets: [], cur: [], circles: null, succ: null, layer: new Map() };
const keyOf = (n) => n.properties?.id ?? String(n.id);

function setupPicker(nodes, links, circles) {
  $("picker").hidden = false;
  // walk only the puzzle's own edges (the most frequent type), not the SHORTCUT_TO the run added
  const counts = d3.rollup(links, (v) => v.length, (l) => l.type);
  const main = [...counts].sort((a, b) => b[1] - a[1])[0]?.[0];
  pk.succ = d3.group(links.filter((l) => l.type === main), (l) => keyOf(l.source));
  pk.layer = new Map(nodes.map((n) => [keyOf(n), n.properties?.layer]));
  pk.circles = circles;
  circles.on("click", (e, d) => {
    const k = keyOf(d);
    const inSet = pk.sets.findIndex((s) => s.includes(k));
    if (pk.cur.includes(k)) pk.cur = pk.cur.filter((x) => x !== k);
    else if (inSet >= 0) { pk.sets[inSet] = pk.sets[inSet].filter((x) => x !== k); pk.sets = pk.sets.filter((s) => s.length); }
    else pk.cur.push(k);
    renderPicker();
  });
  renderPicker();
}

// can svr reach out without stepping on any device of `set`?
function bypassable(set) {
  const avoid = new Set(set);
  if (avoid.has("svr") || avoid.has("out")) return null;
  const seen = new Set(["svr"]), todo = ["svr"];
  while (todo.length) {
    const k = todo.pop();
    if (k === "out") return true;
    for (const l of pk.succ.get(k) || []) {
      const t = keyOf(l.target);
      if (!seen.has(t) && !avoid.has(t)) { seen.add(t); todo.push(t); }
    }
  }
  return false;
}

function verdict(set) {
  const b = bypassable(set);
  if (b === null) return `<span class="ok">${set.includes("svr") ? "start" : "end"}</span>`;
  if (!b) return `<span class="ok">✓ unavoidable</span>`;
  if (set.length === 1 && CHECKPOINTS.includes(set[0])) return `<span class="cp">◆ checkpoint</span>`;
  return `<span class="bad">✗ can be bypassed</span>`;
}

function layersOf(set) {
  const ls = [...new Set(set.map((k) => pk.layer.get(k)).filter((x) => x != null))].sort((a, b) => a - b);
  return ls.length ? `L${ls.join(",")}` : "";
}

function renderPicker() {
  const chip = (set, i, cur) => `<span class="chip${cur ? " cur" : ""}"><span class="ix">${cur ? "current" : "#" + i}</span>` +
    `[${set.map(esc).join(", ")}] <span class="ix">${layersOf(set)}</span> ${cur ? "" : verdict(set)}</span>`;
  $("pkSets").innerHTML = pk.sets.map((s, i) => chip(s, i, false)).join("") +
    (pk.cur.length ? chip(pk.cur, 0, true) : `<span class="chip cur"><span class="ix">current</span>click devices…</span>`);
  const all = [...pk.sets, pk.cur];
  const missing = CHECKPOINTS.filter((c) => pk.layer.has(c) && !all.some((s) => s.includes(c)));
  const mixed = CHECKPOINTS.filter((c) => all.some((s) => s.includes(c) && s.length > 1));
  const warn = [
    missing.length && `Part 2 only counts paths through ${CHECKPOINTS.join(" and ")}: ${missing.join(", ")} missing.`,
    mixed.length && `${mixed.join(", ")} must be a stopover on ${mixed.length > 1 ? "their" : "its"} own, not mixed with other devices.`,
  ].filter(Boolean);
  $("pkWarn").hidden = !warn.length;
  $("pkWarn").textContent = warn.length ? "⚠ " + warn.join(" ") + " Use & run fixes this (each checkpoint alone, at its layer)." : "";
  const where = new Map();
  pk.sets.forEach((s) => s.forEach((k) => where.set(k, "set")));
  pk.cur.forEach((k) => where.set(k, "cur"));
  pk.circles?.attr("stroke", (d) => (where.get(keyOf(d)) === "cur" ? "var(--accent)" : where.get(keyOf(d)) === "set" ? "var(--ink)" : "var(--panel)"))
    .attr("stroke-width", (d) => (where.has(keyOf(d)) ? 2.5 : 1));
}

const cypherLit = (v) => Array.isArray(v) ? "[" + v.map(cypherLit).join(", ") + "]"
  : v && typeof v === "object" ? "{" + Object.entries(v).map(([k, x]) => `${k}: ${cypherLit(x)}`).join(", ") + "}"
  : JSON.stringify(v);

$("pkNext").onclick = () => { if (pk.cur.length) { pk.sets.push(pk.cur); pk.cur = []; } renderPicker(); };
$("pkUndo").onclick = () => { if (pk.cur.length) pk.cur.pop(); else pk.sets.pop(); renderPicker(); };
$("pkClear").onclick = () => { pk.sets = []; pk.cur = []; renderPicker(); };
$("pkLoad").onclick = async () => {
  const env = await query(`RETURN ${$("params").value.trim() || "{}"} AS m`);
  if (env.error) { $("graphInfo").textContent = "Parameters: " + env.error; return; }
  pk.sets = (env.rows[0].m.stopovers || []).map((s) => [...s]); pk.cur = [];
  renderPicker();
};
$("pkUse").onclick = async () => {
  let sets = [...pk.sets, ...(pk.cur.length ? [pk.cur] : [])].map((s) => [...s]);
  if (sets.length) { // an empty list is fine too: the run builds the graph, part 2 stays empty
    // checkpoints: each one alone, at its layer (part 2 only counts paths through them)
    const cps = CHECKPOINTS.filter((c) => pk.layer.has(c));
    sets = sets.map((s) => s.filter((k) => !cps.includes(k))).filter((s) => s.length);
    const minL = (s) => Math.min(...s.map((k) => pk.layer.get(k) ?? Infinity));
    for (const c of cps) {
      const at = sets.findIndex((s) => minL(s) > pk.layer.get(c));
      sets.splice(at < 0 ? sets.length : at, 0, [c]);
    }
    if (!sets[0].includes("svr")) sets.unshift(["svr"]);
    if (!sets[sets.length - 1].includes("out")) sets.push(["out"]);
  }
  const env = await query(`RETURN ${$("params").value.trim() || "{}"} AS m`);
  const m = env.error ? {} : env.rows[0].m;
  pk.sets = sets; pk.cur = [];
  $("params").value = cypherLit({ ...m, stopovers: sets });
  $("params").dispatchEvent(new Event("input"));
  renderPicker();
  run();
};

// ---------- getting your input in: drop, file picker, bookmarklet ----------
const AOC = "https://adventofcode.com";
function useInput(text, from, year = cur.year, day = cur.day) {
  text = text.replace(/\r\n/g, "\n");
  if (!validDay(year, day)) { setStatus(`${year} day ${day} is not an Advent of Code day`, true); return; }
  if (cur.year !== year || cur.day !== day) select(year, day);
  setSource("mine");
  $("input").value = text;
  store.set(key("input"), text);
  setStatus(`your ${year} day ${day} input, from ${from}: ${text.split("\n").filter(Boolean).length} lines. Press Run.`);
}

// drop a file on the input box, or pick one
const inputBox = $("input");
inputBox.addEventListener("dragover", (e) => {
  if ([...e.dataTransfer.types].includes("Files")) { e.preventDefault(); inputBox.classList.add("dragover"); }
});
inputBox.addEventListener("dragleave", () => inputBox.classList.remove("dragover"));
inputBox.addEventListener("drop", async (e) => {
  const file = e.dataTransfer.files?.[0];
  inputBox.classList.remove("dragover");
  if (!file) return; // dropped text: let the textarea handle it
  e.preventDefault();
  useInput(await file.text(), file.name);
});
$("openFile").onclick = () => $("fileInput").click();
$("fileInput").onchange = async () => {
  const file = $("fileInput").files[0];
  if (file) useInput(await file.text(), file.name);
  $("fileInput").value = "";
};

// The bookmarklet runs on adventofcode.com (your logged-in tab): it reads that day's input there,
// opens this page and hands the text over with postMessage. Nothing goes through a server, and the
// input is never put in a URL. This page only accepts the message from https://adventofcode.com.
const PAGE = location.origin + location.pathname;
const bookmarklet = `(()=>{const T=${JSON.stringify(PAGE)},O=new URL(T).origin,
m=location.pathname.match(/^\\/(\\d{4})\\/day\\/(\\d+)/);
if(location.origin!==${JSON.stringify(AOC)}||!m){alert("AoC → Cypher: open a puzzle page on adventofcode.com first.");return}
const w=window.open(T+"#"+m[1]+"/"+m[2],"aoc-cypher");
if(!w){alert("AoC → Cypher: allow pop-ups for adventofcode.com.");return}
fetch("/"+m[1]+"/day/"+m[2]+"/input").then(r=>{if(!r.ok)throw new Error("HTTP "+r.status+" (logged in?)");return r.text()})
.then(t=>{const msg={type:"aoc-input",year:+m[1],day:+m[2],input:t};let n=0;
const iv=setInterval(()=>{try{w.postMessage(msg,O)}catch(e){}if(++n>80)clearInterval(iv)},250);
addEventListener("message",e=>{if(e.origin===O&&e.data==="aoc-input-ok")clearInterval(iv)})})
.catch(e=>alert("AoC → Cypher: "+e.message))})()`.replace(/\n/g, "");
$("bookmarklet").href = "javascript:" + encodeURIComponent(bookmarklet);
$("bookmarklet").onclick = (e) => {
  e.preventDefault();
  setStatus("drag this link to your bookmarks bar, then click it on a puzzle page of adventofcode.com");
};

let lastImport = null;
window.addEventListener("message", (e) => {
  if (e.origin !== AOC) return;
  const m = e.data;
  if (!m || m.type !== "aoc-input" || typeof m.input !== "string" || m.input.length > 2_000_000
      || !Number.isInteger(m.year) || !Number.isInteger(m.day)) return;
  e.source?.postMessage("aoc-input-ok", e.origin);
  const sig = `${m.year}/${m.day}/${m.input.length}/${m.input.slice(0, 64)}`;
  if (sig === lastImport) return; // the bookmarklet repeats until it hears back
  lastImport = sig;
  useInput(m.input, "adventofcode.com", m.year, m.day);
});

// ---------- exploratory mode ----------
function setHash() {
  history.replaceState(null, "", `#${cur.year}/${cur.day}${variant ? "/" + variant : ""}`
    + (relateVer !== data.relate ? `?relate=${relateVer}` : ""));
}
function renderVariants() {
  const vs = cur.variants || [];
  $("variant").hidden = !explore || !vs.length;
  $("variant").innerHTML = [`<option value="">main solution</option>`,
    ...vs.map((v) => `<option value="${esc(v.name)}">variant: ${esc(v.name)}</option>`)].join("");
  $("variant").value = variant || "";
  $("moreVariants").hidden = explore || !vs.length;
  $("moreVariants").textContent = `+${vs.length} exploratory variant${vs.length > 1 ? "s" : ""}`;
}
function setVariant(v) {
  variant = v || null;
  renderVariants(); loadCode(); setSource(source);
  $("steps").innerHTML = ""; setAnswer("p1", null); setAnswer("p2", null);
  setHash();
}
function setExplore(on) {
  explore = on;
  store.set("aoc:explore", on ? "1" : null);
  $("explore").checked = on;
  document.body.classList.toggle("exploring", on);
  if (!cur) return;
  if (!on && variant) setVariant(null); else renderVariants();
}
$("explore").onchange = () => setExplore($("explore").checked);
$("variant").onchange = () => setVariant($("variant").value);
$("moreVariants").onclick = () => setExplore(true);

// ---------- boot ----------
const [[hy, hd, hv]] = hashParts();
if (hv) explore = true;  // a link to a variant opens exploratory mode
setExplore(explore);
select(+hy || solvedYears[0] || lastYear, +hd || 1, hv ? decodeURIComponent(hv) : null);
// the bookmarklet reuses an open tab by changing its hash: follow it (and a ?relate= version in it)
window.addEventListener("hashchange", () => {
  const [[y, d, v], q] = hashParts();
  if (q.get("relate")) setRelate(q.get("relate"));
  if (+y !== cur.year || +d !== cur.day || (v ? decodeURIComponent(v) : null) !== variant) select(+y, +d, v ? decodeURIComponent(v) : null);
});
startWorker();
