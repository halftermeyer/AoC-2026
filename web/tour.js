// The tour: one step per solved day of a year, on a graph shaped like a Christmas tree (canvas, pseudo-3D).
// Each step shows the puzzle (web/tour-<year>.js), the Cypher behind it, and runs the day's main solution on the
// puzzle's example in the same Relate WASM worker as the app (worker.js).
import { highlight } from "./cypher-hl.js";
import * as T from "./tour-2026.js";

const $ = (id) => document.getElementById(id);
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;

const data = await (await fetch("data.json", { cache: "no-cache" })).json();
const YEAR = T.year, DAYS_IN_YEAR = YEAR >= 2025 ? 12 : 25;
const solved = data.days.filter((d) => d.year === YEAR).sort((a, b) => a.day - b.day);
const byDay = new Map(solved.map((d) => [d.day, d]));
const titleOf = (d) => (d.code.match(/^\/\/ Advent of Code \d+ - Day \d+: (.+)$/m) || [])[1] ?? `Day ${d.day}`;

// ---------- steps ----------
// the whole year solved: the closing step celebrates instead of counting the days left
const complete = solved.length >= DAYS_IN_YEAR && !!T.outroDone;
const steps = [{ kind: "intro" }, ...solved.map((d) => ({ kind: "day", day: d.day })), { kind: "outro" }];
const STEP_MS = { intro: 16000, day: 26000, outro: 16000 };

// ---------- Relate (WASM) worker, one run at a time ----------
const worker = new Worker(`worker.js?v=${data.build ?? ""}&relate=${data.relate}&bundled=${data.relate}`, { type: "module" });
let job = null;
const queue = [];
let qid = 1;
const pendingQ = new Map();
worker.onmessage = ({ data: m }) => {
  if (m.type === "queryResult") { pendingQ.get(m.id)?.(m.env); pendingQ.delete(m.id); return; }
  if (m.type === "loadError") { engineError = m.error; renderLive(); return; }
  if (!job) return;
  if (m.type === "result") { if (m.env.error) job.error = m.env.error; else job.envs.push(m.env); }
  if (m.type === "fatal") job.error = m.error;
  if (m.type === "done" || m.type === "fatal") {
    // `after` reads the graph the run left, before the next run replaces it
    const j = job;
    (j.after && !j.error ? j.after().catch((e) => ({ error: String(e) })) : Promise.resolve(null))
      .then((x) => { j.extra = x; job = null; j.resolve(j); pump(); });
  }
};
let engineError = null;
const query = (q, params) => new Promise((res) => { const id = qid++; pendingQ.set(id, res); worker.postMessage({ type: "query", id, query: q, params }); });
function pump() {
  if (job || !queue.length) return;
  job = queue.shift();
  worker.postMessage({ type: "run", statements: job.statements, params: { data: job.input }, paramsLiteral: job.params,
                       continueOnError: false, preview: job.preview });
}
const runScript = (code, input, params, after = null) => new Promise((resolve) => {
  queue.push({ statements: splitStatements(code), input, params, preview: headerPreview(code), envs: [], resolve, after });
  pump();
});
// same rules as aoc.py / app.js
const splitStatements = (src) => src.split(/;[ \t]*$/m).map((s) => s.trim()).filter((s) => s.replace(/\/\/[^\n]*/g, "").trim());
const headerParams = (src, key) => (src.match(new RegExp(`^//\\s*@${key}\\s+(\\{.*\\})\\s*$`, "m")) || [])[1] || null;
const headerPreview = (src) => ((src.match(/^\/\/\s*@preview\s+([\w,\s-]+?)\s*$/m) || [])[1] || "").split(",").map((s) => s.trim()).filter(Boolean).join(",");
const fmt = (v) => v == null ? "null" : typeof v === "object" && "$big" in v ? v.$big
  : typeof v === "number" ? v.toLocaleString("en-US") : Array.isArray(v) ? v.map(fmt).join(", ") : String(v);

// the answers of a day on its example(s): part 2 from the second example when the page has one
const results = new Map();
function answers(day) {
  if (results.has(day)) return results.get(day);
  const d = byDay.get(day);
  const t0 = performance.now();
  const pick = (j, col) => { for (const e of j.envs) if (e.rows?.[0] && col in e.rows[0]) return e.rows[0][col]; return undefined; };
  const p = (async () => {
    const a = await runScript(d.code, d.example, headerParams(d.code, "example-params"));
    let part1 = pick(a, "part1"), part2 = pick(a, "part2"), error = a.error;
    if (d.example2 != null && !error) {
      const b = await runScript(d.code, d.example2, headerParams(d.code, "example2-params"));
      part2 = pick(b, "part2") ?? part2; error = b.error;
    }
    return { part1, part2, error, secs: (performance.now() - t0) / 1000 };
  })();
  results.set(day, p);
  return p;
}

// the graph a day's graph version leaves on the example (at most MAXG nodes are drawn)
const MAXG = 1500, MAXLONE = 200;
const graphs = new Map();
const graphVariant = (day) => byDay.get(day)?.variants.find((v) => v.name === "graph") ?? null;
function graphOf(day) {
  if (graphs.has(day)) return graphs.get(day);
  const d = byDay.get(day), g = graphVariant(day);
  if (!g) return null;
  const params = headerParams(g.code, "example-params") ?? headerParams(d.code, "example-params");
  const p = runScript(g.code, d.example, params, async () => {
    // nodes with relationships first; at most MAXLONE nodes without any (A* states, unreached values)
    const ne = await query(`MATCH (n) WHERE EXISTS { (n)--() } RETURN n LIMIT ${MAXG}`);
    if (ne.error) return { error: ne.error };
    const lone = await query(`MATCH (n) WHERE NOT EXISTS { (n)--() } RETURN n LIMIT ${Math.min(MAXLONE, MAXG - ne.rows.length)}`);
    ne.rows.push(...(lone.rows ?? []));
    const ids = ne.rows.map((r) => r.n.id);
    const re = await query("MATCH (a)-[r]->(b) WHERE id(a) IN $ids AND id(b) IN $ids RETURN r LIMIT 6000", { ids });
    const nc = await query("MATCH (n) RETURN count(n) AS c");
    const rc = await query("MATCH ()-[r]->() RETURN count(r) AS c");
    return {
      nodes: ne.rows.map((r) => ({ id: r.n.id, labels: r.n.labels ?? [], label: (r.n.labels ?? []).join(":") || "(no label)",
                                   props: r.n.properties ?? {} })),
      rels: (re.rows ?? []).map((r) => ({ id: r.r.id, a: r.r.start_node, b: r.r.end_node, type: r.r.type, props: r.r.properties ?? {} })),
      nodeTotal: nc.rows?.[0]?.c ?? 0, relTotal: rc.rows?.[0]?.c ?? 0, error: re.error,
    };
  }).then((j) => (j.error ? { error: j.error } : j.extra ?? { error: "no graph" }));
  graphs.set(day, p);
  return p;
}

// ---------- the step's text and Live Cypher card ----------
let cur = 0, codeVersion = null;
const holly = `<svg viewBox="0 0 16 16" aria-hidden="true"><path d="M8 9c-2-3-5-3-7-2 1 2 0 3 1 5 2-1 4 0 6-3zm0 0c2-3 5-3 7-2-1 2 0 3-1 5-2-1-4 0-6-3z" fill="#4fe39a"/><circle cx="6.6" cy="8.6" r="1.6" fill="#ff4d5e"/><circle cx="9.4" cy="8.6" r="1.6" fill="#ff4d5e"/><circle cx="8" cy="6.6" r="1.6" fill="#ff4d5e"/></svg>`;
const num = (i) => String(i).padStart(2, "0");

// the whole script of one version as it runs, without the comment lines (the card scrolls)
function scriptView(code) {
  return splitStatements(code)
    .map((x) => x.split("\n").filter((l) => !/^\s*\/\//.test(l)).join("\n").trim())
    .filter(Boolean).join("\n\n");
}

function renderStep() {
  const st = steps[cur];
  const n = `${num(cur + 1)} / ${num(steps.length)}`;
  let html;
  if (st.kind === "day") {
    const d = byDay.get(st.day), c = T.days[st.day] ?? {};
    html = `<div class="eyebrow">${holly}<span>${n}</span><b>Day ${st.day} · ${esc(titleOf(d))}</b></div>
      <h1>${esc(c.tagline ?? titleOf(d))}</h1>
      ${c.puzzle ? `<p><span class="lbl">The puzzle</span>${esc(c.puzzle)}</p>` : ""}
      ${c.cypher ? `<p><span class="lbl cy">In Cypher</span>${esc(c.cypher)}</p>` : ""}
      <div class="links">
        <a class="pill primary" href="./#${YEAR}/${st.day}">Open in the app →</a>
        <a class="pill" href="https://adventofcode.com/${YEAR}/day/${st.day}" target="_blank" rel="noopener">The puzzle ↗</a>
      </div>`;
  } else {
    const c = st.kind === "intro" ? T.intro : complete ? T.outroDone : T.outro;
    html = `<div class="eyebrow">${holly}<span>${n}</span><b>${esc(c.eyebrow)}</b></div>
      <h1>${esc(c.title)}</h1><p>${esc(c.text)}</p><p>${esc(c.more)}</p>
      <div class="links">${st.kind === "intro"
        ? `<button class="pill primary" id="go">Start the tour →</button>`
        : `<a class="pill primary" href="./#${YEAR}/${solved.at(-1)?.day ?? 1}">Open the app →</a>
           <button class="pill" id="again">Again from the top</button>`}
        <a class="pill" href="https://github.com/halftermeyer/AoC-2026" target="_blank" rel="noopener">Source ↗</a></div>`;
  }
  $("copy").innerHTML = html;
  $("copy").classList.remove("fade"); void $("copy").offsetWidth; $("copy").classList.add("fade");
  $("go")?.addEventListener("click", () => go(1));
  $("again")?.addEventListener("click", () => go(0));
  codeVersion = null;
  renderXray();
  renderSegs();
  history.replaceState(null, "", st.kind === "day" ? `#${st.day}` : st.kind === "intro" ? "#" : "#end");
}

const introQuery = `UNWIND $days AS d
RETURN count(d) AS days,
       sum(size(d.versions)) AS versions,
       sum(d.lines) AS lines_of_cypher`;
const outroQuery = `UNWIND range(1, $total) AS day
WITH day WHERE NOT day IN $solved
RETURN count(day) AS days_to_go`;
const doneQuery = `UNWIND $solved AS day
RETURN count(day) AS days_solved, 2 * count(day) AS stars`;

let xrayToken = 0;
async function renderXray() {
  const st = steps[cur], token = ++xrayToken;
  const dot = $("dot");
  if (st.kind !== "day") {
    const q = st.kind === "intro" ? introQuery : complete ? doneQuery : outroQuery;
    $("chips").innerHTML = "";
    $("ginfo").hidden = true;
    $("code").innerHTML = highlight(q);
    setRes([]);
    setLive("run", "running…");
    const params = st.kind === "intro"
      ? { days: solved.map((d) => ({ day: d.day, versions: ["main", ...d.variants.map((v) => v.name)],
          lines: [d.code, ...d.variants.map((v) => v.code)].reduce((s, c) => s + c.split("\n").filter((l) => l.trim() && !/^\s*\/\//.test(l)).length, 0) })) }
      : { total: DAYS_IN_YEAR, solved: solved.map((d) => d.day) };
    const t0 = performance.now();
    const env = await query(q, params);
    if (token !== xrayToken) return;
    if (env.error) { setLive("err", env.error); return; }
    const r = env.rows[0];
    setRes(env.columns.map((c) => [fmt(r[c]), c.replace(/_/g, " ")]));
    setLive("ok", `Live from Relate ${data.relate} (WebAssembly) · ${((performance.now() - t0) / 1000).toFixed(2)} s · 1 row`);
    return;
  }
  const d = byDay.get(st.day);
  const versions = [{ name: "main", code: d.code }, ...d.variants];
  const v = versions.find((x) => x.name === codeVersion) ?? versions[0];
  $("chips").innerHTML = versions.map((x) => `<button class="chip" data-v="${esc(x.name)}" aria-pressed="${x === v}">${esc(x.name)}</button>`).join(" ");
  $("code").innerHTML = highlight(scriptView(v.code));
  $("code").scrollTop = 0;
  const hasPart2 = /\bAS part2\b/.test(d.code);  // the last day has a single puzzle
  setRes(hasPart2 ? [["…", "part 1"], ["…", "part 2"]] : [["…", "part 1"]], true);
  $("ginfo").hidden = true;
  if (engineError) { setLive("err", engineError); return; }
  setLive("run", "running the main solution on the example…");
  const a = await answers(st.day);
  if (token !== xrayToken) return;
  if (a.error) { setLive("err", a.error.slice(0, 160)); return; }
  const two = d.example2 != null;
  setRes([[fmt(a.part1), two ? "part 1 · example 1" : "part 1"],
    ...(hasPart2 ? [[fmt(a.part2), two ? "part 2 · example 2" : "part 2"]] : [])]);
  setLive("ok", `Live from Relate ${data.relate} (WebAssembly) · main solution on the puzzle's example${d.example2 != null ? "s" : ""} · ${a.secs.toFixed(2)} s`);
  // the graph version's graph, drawn in place of the ornament
  if (graphVariant(st.day)) {
    $("ginfo").hidden = false;
    $("ginfo").innerHTML = `<span class="gl">building the graph with day${num(st.day)}.graph.cypher…</span>`;
    const g = await graphOf(st.day);
    if (token !== xrayToken) return;
    if (g.error) $("ginfo").innerHTML = `<span class="gl">the graph version stopped: ${esc(g.error.slice(0, 120))}</span>`;
    else { showGraph(st.day, g); renderLegend(st.day, g); }
  }
  // warm the next day's run while this one is read
  const nx = steps[cur + 1];
  if (nx?.kind === "day") answers(nx.day);
}
function renderLegend(day, g) {
  const counts = new Map(); for (const n of g.nodes) counts.set(n.label, (counts.get(n.label) ?? 0) + 1);
  const types = new Map(); for (const r of g.rels) types.set(r.type, (types.get(r.type) ?? 0) + 1);
  const part = g.nodeTotal > g.nodes.length ? `${g.nodes.length.toLocaleString("en-US")} drawn of ` : "";
  $("ginfo").innerHTML = `<span class="gl">On the tree: the graph <b>day${num(day)}.graph.cypher</b> leaves on the example,
    ${part}${g.nodeTotal.toLocaleString("en-US")} nodes and ${g.relTotal.toLocaleString("en-US")} relationships</span>
    <span class="lg">${[...counts].map(([l, c]) => `<span><i style="background:${labelColor(day, l)}"></i>:${esc(l)} ${c.toLocaleString("en-US")}</span>`).join("")}
    ${[...types].map(([t, c]) => `<span><i class="rel" style="background:${typeColor(day, t)}"></i>${esc(t)} ${c.toLocaleString("en-US")}</span>`).join("")}</span>`;
}
function setRes(items, wait = false) {
  $("res").innerHTML = items.map(([v, u]) => `<div><div class="n${wait ? " wait" : ""}">${esc(v)}</div><div class="u">${esc(u)}</div></div>`).join("");
}
function setLive(state, text) { $("dot").className = state === "ok" ? "" : state; $("live").textContent = text; }
function renderLive() { if (engineError) setLive("err", engineError); }
$("chips").addEventListener("click", (e) => {
  const b = e.target.closest("[data-v]"); if (!b) return;
  codeVersion = b.dataset.v;
  const d = byDay.get(steps[cur].day);
  const v = [{ name: "main", code: d.code }, ...d.variants].find((x) => x.name === codeVersion);
  for (const c of $("chips").children) c.setAttribute("aria-pressed", c === b);
  $("code").innerHTML = highlight(scriptView(v.code));
  $("code").scrollTop = 0;
  pause(true);
});

// ---------- progress, timer, controls ----------
let stepStart = performance.now(), paused = reduced, pausedAt = performance.now();
function renderSegs() {
  $("segs").innerHTML = steps.map((s, i) => `<button class="seg${i < cur ? " done" : ""}" data-i="${i}" title="${
    s.kind === "day" ? `Day ${s.day}: ${esc(titleOf(byDay.get(s.day)))}` : s.kind === "intro" ? "Welcome" : "Still to come"}"><span></span></button>`).join("");
}
$("segs").addEventListener("click", (e) => { const b = e.target.closest("[data-i]"); if (b) go(+b.dataset.i); });
function go(i) {
  sel = null; hover = null; renderInspector();
  cur = (i + steps.length) % steps.length;
  stepStart = performance.now(); if (paused) pausedAt = stepStart;
  renderStep(); focusCamera();
}
function pause(on = !paused) {
  if (on === paused) return;
  if (on) pausedAt = performance.now(); else stepStart += performance.now() - pausedAt;
  paused = on;
  $("pause").textContent = paused ? "Play" : "Pause";
  $("timerK").textContent = paused ? "Paused" : "Next step in";
}
$("pause").onclick = () => pause();
$("timer").onclick = () => pause();
$("prev").onclick = () => go(cur - 1);
$("next").onclick = () => go(cur + 1);
addEventListener("keydown", (e) => {
  if (e.target.closest?.("input, textarea")) return;
  if (e.key === "ArrowRight") go(cur + 1);
  else if (e.key === "ArrowLeft") go(cur - 1);
  else if (e.key === " ") { e.preventDefault(); pause(); }
  else if (e.key === "x" || e.key === "X") setXray();
  else if (e.key === "Escape") { if (sel) { sel = null; renderInspector(); } else if (xray) setXray(false); else location.href = "./"; }
});
document.addEventListener("visibilitychange", () => { if (document.hidden) pause(true); });
$("pause").textContent = paused ? "Play" : "Pause";
if (paused) $("timerK").textContent = "Paused";
function tickTimer(now) {
  const len = STEP_MS[steps[cur].kind];
  const el = (paused ? pausedAt : now) - stepStart;
  if (!paused && el >= len) { go(cur + 1); return; }
  const f = Math.min(1, el / len);
  $("ring").style.strokeDashoffset = String(100.5 * f);
  $("timerV").textContent = `0:${String(Math.ceil((len - el) / 1000)).padStart(2, "0")}`;
  const seg = $("segs").children[cur]?.firstChild;
  if (seg) seg.style.width = `${f * 100}%`;
}

// ---------- the scene: a Christmas tree of clusters ----------
const PALETTE = ["#ff4d5e", "#ffd36b", "#4fe39a", "#8fd8ff", "#ff8ad8", "#ffffff", "#b9a6ff", "#ffa24d"];
let seed = 2026;
const rnd = () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646;
const nodes = [], edges = [], hubs = [];
const add = (n) => (nodes.push(n), nodes.length - 1);
const lines = (c) => c.split("\n").filter((l) => l.trim() && !/^\s*\/\//.test(l)).length;
function sphere(r) {
  const u = rnd() * 2 - 1, t = rnd() * Math.PI * 2, s = Math.sqrt(1 - u * u), k = r * Math.cbrt(0.25 + 0.75 * rnd());
  return [k * s * Math.cos(t), k * u, k * s * Math.sin(t)];
}
for (let day = 1; day <= DAYS_IN_YEAR; day++) {
  const i = day - 1, f = i / (DAYS_IN_YEAR - 1);
  const y = 250 - f * 470, r = 40 + 230 * (1 - f) ** 1.1, a = i * 2.39;
  const pos = [r * Math.cos(a), y, r * Math.sin(a)];
  const d = byDay.get(day), color = PALETTE[i % PALETTE.length];
  const hub = add({ p: pos, size: d ? 9 : 4, color: d ? color : "#9aa4b8", hub: day, lit: !!d });
  hubs.push({ day, i: hub });
  const versions = d ? [d.code, ...d.variants.map((v) => v.code)] : [""];
  versions.forEach((code, vi) => {
    let center = hub;
    if (vi > 0) {
      const o = sphere(1), len = Math.hypot(...o) || 1;
      center = add({ p: pos.map((x, k) => x + (o[k] / len) * 44), size: 5, color, lit: true });
      edges.push([hub, center, color, 0.5]);
    }
    const count = d ? Math.min(70, 14 + Math.round(lines(code) * 0.6)) : 7;
    for (let k = 0; k < count; k++) {
      const o = sphere(vi ? 26 : 38);
      const s = add({ p: nodes[center].p.map((x, j) => x + o[j]), size: 1 + rnd() * 1.8, color: rnd() < 0.15 ? "#ffffff" : nodes[center].color, lit: !!d });
      edges.push([center, s, nodes[center].color, d ? 0.22 : 0.08]);
    }
  });
}
// the garland: day to day, then up to the star
const star = add({ p: [0, -300, 0], size: 16, color: "#ffd36b", star: true, lit: true });
for (let k = 0; k < hubs.length; k++) edges.push([hubs[k].i, k + 1 < hubs.length ? hubs[k + 1].i : star, "#ffd36b", 0.45, true]);
// a trunk and far stars
for (let k = 0; k < 8; k++) add({ p: [(rnd() - 0.5) * 16, 270 + k * 9, (rnd() - 0.5) * 16], size: 2, color: "#ffa24d", lit: true });
const sky = [];
for (let k = 0; k < 500; k++) { const o = sphere(1); const l = Math.hypot(...o) || 1; sky.push({ p: o.map((x) => (x / l) * 1800), s: rnd() * 1.4 + 0.3, tw: rnd() * 6 }); }

// glow sprites, one per colour
const sprites = new Map();
function sprite(color) {
  if (sprites.has(color)) return sprites.get(color);
  const c = document.createElement("canvas"); c.width = c.height = 64;
  const g = c.getContext("2d"), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, "rgba(255,255,255,1)"); gr.addColorStop(0.12, color); gr.addColorStop(0.35, color + "55");
  gr.addColorStop(1, color + "00");
  g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
  sprites.set(color, c);
  return c;
}

// camera: orbit around a target point
const canvas = $("sky"), ctx = canvas.getContext("2d");
let W = 0, H = 0, DPR = 1;
function resize() {
  DPR = Math.min(2, devicePixelRatio || 1); W = innerWidth; H = innerHeight;
  canvas.width = W * DPR; canvas.height = H * DPR;
  drawGarland();
}
addEventListener("resize", resize);
const cam = { yaw: 0.6, pitch: -0.12, dist: 1100, t: [0, -20, 0], cx: 0.6, cy: 0.5 };
const want = { ...cam, t: [...cam.t] };
const mobile = () => W < 820;
function focusCamera() {
  const st = steps[cur];
  if (st.kind === "day") {
    const h = nodes[hubs[st.day - 1].i];
    want.t = [...h.p]; want.dist = xray ? 250 : 430;
    want.cx = mobile() ? 0.5 : 0.52; want.cy = mobile() ? 0.3 : 0.42;
    // turn the tree so the day's ornament faces us
    const a = Math.atan2(h.p[2], h.p[0]);
    want.yaw = nearestAngle(cam.yaw, Math.PI / 2 - a + 0.5); want.pitch = -0.15;
  } else {
    want.t = [0, -30, 0]; want.dist = st.kind === "intro" ? 1150 : 1000; want.pitch = -0.1;
    want.cx = mobile() ? 0.5 : 0.62; want.cy = mobile() ? 0.35 : 0.52;
  }
}
const nearestAngle = (from, to) => to + Math.round((from - to) / (2 * Math.PI)) * 2 * Math.PI;

// drag to orbit, wheel to zoom, click an ornament
let drag = null;
canvas.addEventListener("pointerdown", (e) => { drag = { x: e.clientX, y: e.clientY, moved: 0 }; canvas.setPointerCapture(e.pointerId); canvas.classList.add("dragging"); });
canvas.addEventListener("pointermove", (e) => {
  if (!drag) {
    hover = hitTest(e.clientX, e.clientY);
    canvas.style.cursor = hover ? "pointer" : "";
    showTip(e.clientX, e.clientY);
    return;
  }
  const dx = e.clientX - drag.x, dy = e.clientY - drag.y;
  drag.moved += Math.abs(dx) + Math.abs(dy); drag.x = e.clientX; drag.y = e.clientY;
  want.yaw += dx * 0.006; want.pitch = Math.max(-1.2, Math.min(1.2, want.pitch + dy * 0.004));
  if (drag.moved > 6) pause(true);
});
canvas.addEventListener("pointerup", (e) => {
  canvas.classList.remove("dragging");
  const hit = drag && drag.moved < 6 ? hitTest(e.clientX, e.clientY) : null;
  if (hit) {
    sel = hit; pause(true); renderInspector(); $("tip").hidden = true;
  } else if (drag && drag.moved < 6) {
    if (sel) { sel = null; renderInspector(); }
    let best = null, bd = 34;
    for (const h of hubs) { const s = nodes[h.i].s; if (s && nodes[h.i].lit) { const dd = Math.hypot(s.x - e.clientX, s.y - e.clientY); if (dd < bd) { bd = dd; best = h.day; } } }
    if (best != null) go(steps.findIndex((s) => s.day === best));
  }
  drag = null;
});
canvas.addEventListener("pointerleave", () => { hover = null; $("tip").hidden = true; });
canvas.addEventListener("wheel", (e) => { e.preventDefault(); want.dist = Math.max(220, Math.min(2200, want.dist * Math.exp(e.deltaY * 0.001))); }, { passive: false });

// snow, in screen space
const flakes = Array.from({ length: reduced ? 0 : 140 }, () => ({ x: Math.random(), y: Math.random(), r: Math.random() * 1.8 + 0.4, v: Math.random() * 0.25 + 0.12, ph: Math.random() * 6 }));

function project(p, cosY, sinY, cosP, sinP, f) {
  const x = p[0] - cam.t[0], y = p[1] - cam.t[1], z = p[2] - cam.t[2];
  const x1 = x * cosY - z * sinY, z1 = x * sinY + z * cosY;
  const y2 = y * cosP - z1 * sinP, z2 = y * sinP + z1 * cosP;
  const d = z2 + cam.dist;
  if (d < 30) return null;
  const k = f / d;
  return { x: W * cam.cx + x1 * k, y: H * cam.cy + y2 * k, k, d };
}

let last = performance.now();
function frame(now) {
  const dt = Math.min(50, now - last); last = now;
  const e = 1 - Math.pow(0.94, dt / 16);
  if (!paused && !drag && !reduced) want.yaw += dt * 0.00004;
  cam.yaw += (want.yaw - cam.yaw) * e; cam.pitch += (want.pitch - cam.pitch) * e; cam.dist += (want.dist - cam.dist) * e;
  cam.cx += (want.cx - cam.cx) * e; cam.cy += (want.cy - cam.cy) * e;
  for (let k = 0; k < 3; k++) cam.t[k] += (want.t[k] - cam.t[k]) * e;

  ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
  ctx.clearRect(0, 0, W, H);
  const f = Math.min(W, H) * 1.05;
  const cy = Math.cos(cam.yaw), sy = Math.sin(cam.yaw), cp = Math.cos(cam.pitch), sp = Math.sin(cam.pitch);
  const t = now / 1000;
  const focusDay = steps[cur].kind === "day" ? steps[cur].day : null;
  const gf = G ? G.fade : 0;   // how far the day's ornament has turned into its real graph

  ctx.globalCompositeOperation = "lighter";
  // far stars
  for (const s of sky) {
    const q = project(s.p, cy, sy, cp, sp, f); if (!q) continue;
    ctx.globalAlpha = 0.25 + 0.25 * Math.sin(t * 1.3 + s.tw);
    ctx.fillStyle = "#cfe3ff"; ctx.fillRect(q.x, q.y, s.s, s.s);
  }
  for (const n of nodes) n.s = project(n.p, cy, sy, cp, sp, f);
  // edges
  ctx.lineWidth = 1;
  for (const [a, b, color, alpha, garland] of edges) {
    const p = nodes[a].s, q = nodes[b].s; if (!p || !q) continue;
    const dim = focusDay && !garland && nodes[a].hub !== focusDay && nodeDay(a) !== focusDay ? 0.55 : 1;
    const own = gf && !garland && nodeDay(a) === G.day ? 1 - gf : 1;
    ctx.globalAlpha = alpha * dim * own * (xray && G?.fade > 0.5 && !garland ? 0.3 : 1) * Math.min(1, 700 / p.d);
    ctx.strokeStyle = color;
    if (garland) { ctx.lineWidth = 1.6; ctx.setLineDash([2, 5]); }
    ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(q.x, q.y); ctx.stroke();
    if (garland) { ctx.lineWidth = 1; ctx.setLineDash([]); }
  }
  // nodes, far to near
  const order = nodes.map((n, i) => i).filter((i) => nodes[i].s).sort((i, j) => nodes[j].s.d - nodes[i].s.d);
  for (const i of order) {
    const n = nodes[i], q = n.s;
    let size = n.size * q.k * 2.4 * (n.lit ? 1 : 0.8);
    let alpha = n.lit ? 0.95 : 0.35;
    if (n.hub) size *= 1 + 0.12 * Math.sin(t * 2 + n.hub);
    if (n.star) size *= 1 + 0.15 * Math.sin(t * 3);
    if (focusDay && nodeDay(i) !== focusDay && !n.star) alpha *= 0.6;
    if (gf && nodeDay(i) === G.day && !n.star) alpha *= 1 - gf * (n.hub ? 0.75 : 1);
    if (xray && G?.fade > 0.5 && !n.star) alpha *= 0.3;
    if (alpha < 0.01) continue;
    ctx.globalAlpha = alpha;
    const g = sprite(n.color);
    const s = Math.max(2, size * 3.2);
    ctx.drawImage(g, q.x - s / 2, q.y - s / 2, s, s);
  }
  drawGraph(cy, sy, cp, sp, f, focusDay);
  // the star, the focused ornament's halo, the labels
  ctx.globalCompositeOperation = "source-over";
  drawGraphOverlay();
  const sq = nodes[star].s;
  if (sq) drawStar(sq.x, sq.y, 16 * sq.k * 2.4 * (1 + 0.08 * Math.sin(t * 3)), t);
  for (const h of hubs) {
    const n = nodes[h.i], q = n.s; if (!q) continue;
    const d = byDay.get(h.day);
    if (h.day === focusDay) {
      const r = 26 * q.k * 2.4 + 4 * Math.sin(t * 2);
      ctx.globalAlpha = 0.9; ctx.strokeStyle = "#ffffff"; ctx.lineWidth = 2.5;
      ctx.shadowColor = "#ffffff"; ctx.shadowBlur = 24;
      ctx.beginPath(); ctx.arc(q.x, q.y, r, 0, Math.PI * 2); ctx.stroke();
      ctx.shadowBlur = 0;
    }
    ctx.globalAlpha = h.day === focusDay ? 1 : d ? 0.75 : 0.35;
    ctx.fillStyle = "#ffffff";
    ctx.font = `${h.day === focusDay ? 700 : 500} ${h.day === focusDay ? 14 : 11.5}px "Public Sans", system-ui, sans-serif`;
    ctx.textAlign = "center";
    const label = d ? (h.day === focusDay ? titleOf(d) : `Day ${h.day}`) : `Day ${h.day} · soon`;
    ctx.fillText(label, q.x, q.y + Math.max(18, 30 * q.k * 2.4) + 6);
  }
  // snow
  ctx.fillStyle = "#ffffff";
  for (const fl of flakes) {
    fl.y += fl.v * dt / 1000 * 0.12 * (1 + fl.r); if (fl.y > 1.02) { fl.y = -0.02; fl.x = Math.random(); }
    ctx.globalAlpha = 0.35 + fl.r * 0.2;
    ctx.beginPath(); ctx.arc(fl.x * W + Math.sin(t * 0.8 + fl.ph) * 14, fl.y * H, fl.r, 0, Math.PI * 2); ctx.fill();
  }
  ctx.globalAlpha = 1;
  tickTimer(now);
  requestAnimationFrame(frame);
}
// ---------- the graph version's graph, laid out in 3D around the day's ornament ----------
const GCOLORS = ["#8fd8ff", "#ffd36b", "#ff4d5e", "#4fe39a", "#ff8ad8", "#b9a6ff", "#ffa24d", "#ffffff"];
const keyLists = new Map();
const colorFrom = (kind, day, k, shift) => {
  const id = `${kind}${day}`; if (!keyLists.has(id)) keyLists.set(id, []);
  const l = keyLists.get(id); if (!l.includes(k)) l.push(k);
  return GCOLORS[(l.indexOf(k) + shift) % GCOLORS.length];
};
const labelColor = (day, l) => colorFrom("n", day, l, 0);
const typeColor = (day, t) => colorFrom("r", day, t, 3);
const GR = 58;          // radius of the drawn graph, in world units (the halo is ~62)
let G = null;           // { day, n, x, y, z, vx, vy, vz, color, edges, ecolor, iter, scale, fade }
function showGraph(day, g) {
  if (G?.day === day) return;
  const n = g.nodes.length, idx = new Map(g.nodes.map((v, i) => [v.id, i]));
  const x = new Float32Array(n), y = new Float32Array(n), z = new Float32Array(n);
  for (let i = 0; i < n; i++) { const o = sphere(Math.cbrt(n) * 1.2); x[i] = o[0]; y[i] = o[1]; z[i] = o[2]; }
  const rels = g.rels.filter((r) => idx.has(r.a) && idx.has(r.b) && r.a !== r.b);
  const edges = rels.map((r) => [idx.get(r.a), idx.get(r.b)]);
  G = { day, n, x, y, z, vx: new Float32Array(n), vy: new Float32Array(n), vz: new Float32Array(n),
        color: g.nodes.map((v) => labelColor(day, v.label)), edges, data: g.nodes, rels,
        ecolor: rels.map((r) => typeColor(day, r.type)), pts: [],
        adj: Array.from({ length: n }, () => []),
        iter: 0, scale: 1, fade: 0, size: Math.min(4, Math.max(0.9, 4.2 - Math.log10(n + 1) * 1.25)) };
  // nodes without relationships carry no structure: they sit on a faint shell around the graph
  edges.forEach(([a, b], k) => { G.adj[a].push(k); G.adj[b].push(k); });
  sel = null; hover = null; renderInspector();
  G.lone = new Uint8Array(n).fill(1);
  for (const [a, b] of edges) { G.lone[a] = 0; G.lone[b] = 0; }
  const ls = [...G.lone.keys()].filter((i) => G.lone[i]);
  G.shell = new Map(ls.map((i, k) => {
    const u = 1 - (2 * (k + 0.5)) / ls.length, r = Math.sqrt(1 - u * u), a = k * 2.39996;
    return [i, [r * Math.cos(a), u, r * Math.sin(a)]];
  }));
  G.linked = n - ls.length;
  // most of the layout up front (frames may be throttled), the rest settles on screen
  for (let k = 0; k < 250; k++) layoutStep();
}
// force layout: springs on relationships, repulsion between nearby nodes (spatial hash), a pull to the centre
function layoutStep() {
  const { n, x, y, z, vx, vy, vz, edges } = G;
  const cell = 2, grid = new Map(), key = (a, b, c) => `${a},${b},${c}`;
  const lone = G.lone ?? new Uint8Array(n);
  for (let i = 0; i < n; i++) {
    if (lone[i]) continue;
    const k = key(Math.floor(x[i] / cell), Math.floor(y[i] / cell), Math.floor(z[i] / cell));
    (grid.get(k) ?? grid.set(k, []).get(k)).push(i);
  }
  for (let i = 0; i < n; i++) {
    if (lone[i]) continue;
    const cx = Math.floor(x[i] / cell), cy = Math.floor(y[i] / cell), cz = Math.floor(z[i] / cell);
    for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) for (let c = -1; c <= 1; c++) {
      const l = grid.get(key(cx + a, cy + b, cz + c)); if (!l) continue;
      for (const j of l) {
        if (j <= i) continue;
        const dx = x[i] - x[j], dy = y[i] - y[j], dz = z[i] - z[j], d2 = dx * dx + dy * dy + dz * dz + 0.01;
        if (d2 > 4) continue;
        const fr = 0.06 / d2;
        vx[i] += dx * fr; vy[i] += dy * fr; vz[i] += dz * fr; vx[j] -= dx * fr; vy[j] -= dy * fr; vz[j] -= dz * fr;
      }
    }
  }
  for (const [a, b] of edges) {
    const dx = x[b] - x[a], dy = y[b] - y[a], dz = z[b] - z[a], d = Math.sqrt(dx * dx + dy * dy + dz * dz) + 1e-6;
    const fs = (d - 1) * 0.06 / d;
    vx[a] += dx * fs; vy[a] += dy * fs; vz[a] += dz * fs; vx[b] -= dx * fs; vy[b] -= dy * fs; vz[b] -= dz * fs;
  }
  const cool = Math.max(0.15, 1 - G.iter / 500);
  for (let i = 0; i < n; i++) {
    if (lone[i]) continue;
    vx[i] -= x[i] * 0.004; vy[i] -= y[i] * 0.004; vz[i] -= z[i] * 0.004;
    vx[i] *= 0.6; vy[i] *= 0.6; vz[i] *= 0.6;
    x[i] += vx[i] * cool; y[i] += vy[i] * cool; z[i] += vz[i] * cool;
  }
  G.iter++;
}
function drawGraph(cy, sy, cp, sp, f, focusDay) {
  if (!G) return;
  G.fade += ((G.day === focusDay ? 1 : 0) - G.fade) * 0.06;
  if (G.fade < 0.01) return;
  if (G.iter < 600) for (let k = 0; k < (G.n > 800 ? 1 : 2); k++) layoutStep();
  const hub = nodes[hubs[G.day - 1].i].p;
  // keep the drawing GR wide: scale by the mean distance from the centroid
  let mx = 0, my = 0, mz = 0;
  const m = G.linked || 1;
  for (let i = 0; i < G.n; i++) if (!G.lone[i]) { mx += G.x[i]; my += G.y[i]; mz += G.z[i]; }
  mx /= m; my /= m; mz /= m;
  let r = 0;
  for (let i = 0; i < G.n; i++) if (!G.lone[i]) r += Math.hypot(G.x[i] - mx, G.y[i] - my, G.z[i] - mz);
  r = (r / m) * 1.7 || 1;
  G.scale += (GR / r - G.scale) * 0.2;
  const pts = new Array(G.n);
  const shellR = G.linked ? GR * 1.25 : GR;
  for (let i = 0; i < G.n; i++) {
    const o = G.shell.get(i);
    pts[i] = project(o ? [hub[0] + o[0] * shellR, hub[1] + o[1] * shellR, hub[2] + o[2] * shellR]
      : [hub[0] + (G.x[i] - mx) * G.scale, hub[1] + (G.y[i] - my) * G.scale, hub[2] + (G.z[i] - mz) * G.scale], cy, sy, cp, sp, f);
  }
  G.pts = pts;
  // a selected (or hovered) element: it and its neighbourhood stay lit, the rest fades back
  const lit = litSet();
  ctx.lineWidth = 1;
  G.edges.forEach(([a, b], k) => {
    const p = pts[a], q = pts[b]; if (!p || !q) return;
    const on = lit ? lit.edges.has(k) : true;
    ctx.globalAlpha = (lit ? (on ? 0.95 : 0.07) : xray ? 0.6 : 0.4) * G.fade;
    ctx.strokeStyle = G.ecolor[k]; ctx.lineWidth = lit && on ? 1.8 : 1;
    ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(q.x, q.y); ctx.stroke();
  });
  ctx.lineWidth = 1;
  for (let i = 0; i < G.n; i++) {
    const q = pts[i]; if (!q) continue;
    const lone = G.lone[i] && G.linked;
    const s = Math.max(3, G.size * q.k * 2.4 * 3.2 * (lone ? 0.6 : 1));
    ctx.globalAlpha = (lit && !lit.nodes.has(i) ? 0.12 : lone ? 0.35 : 0.95) * G.fade;
    ctx.drawImage(sprite(G.color[i]), q.x - s / 2, q.y - s / 2, s, s);
  }
}
// the nodes and relationships to keep lit: the selection (else the hovered element) and its neighbours
function litSet() {
  const t = sel ?? hover;
  if (!t || !G) return null;
  const nodes = new Set(), edges = new Set();
  if (t.kind === "node") {
    nodes.add(t.i);
    for (const k of G.adj[t.i]) { edges.add(k); nodes.add(G.edges[k][0]); nodes.add(G.edges[k][1]); }
  } else { edges.add(t.k); nodes.add(G.edges[t.k][0]); nodes.add(G.edges[t.k][1]); }
  return { nodes, edges };
}
// X-ray mode and selection marks, drawn over the glow
function drawGraphOverlay() {
  if (!G || G.fade < 0.5 || !G.pts.length) return;
  const pts = G.pts, lit = litSet();
  ctx.globalAlpha = G.fade;
  ctx.textAlign = "center"; ctx.lineJoin = "round";
  const text = (str, x, y, color, font) => {
    ctx.font = font; ctx.lineWidth = 3; ctx.strokeStyle = "rgba(2,4,11,.85)";
    ctx.strokeText(str, x, y); ctx.fillStyle = color; ctx.fillText(str, x, y);
  };
  if (xray) {
    // everything on small graphs; on big ones, the lit neighbourhood only
    const showNode = (i) => (G.n <= 80 || lit?.nodes.has(i)) && !(G.lone[i] && G.linked && !lit?.nodes.has(i));
    const showEdge = (k) => (G.edges.length <= 60 && !lit) || lit?.edges.has(k);
    G.edges.forEach(([a, b], k) => {
      const p = pts[a], q = pts[b]; if (!p || !q || !showEdge(k)) return;
      text(G.rels[k].type, (p.x + q.x) / 2, (p.y + q.y) / 2 + 3, G.ecolor[k], `500 9.5px "Fira Code", monospace`);
    });
    for (let i = 0; i < G.n; i++) {
      const q = pts[i]; if (!q || !showNode(i)) continue;
      text(caption(i), q.x, q.y - 9, "#ffffff", `500 10.5px "Fira Code", monospace`);
    }
  }
  const t = sel ?? hover;
  if (t?.kind === "node" && pts[t.i]) {
    const q = pts[t.i];
    ctx.strokeStyle = "#ffffff"; ctx.lineWidth = sel ? 2 : 1.2; ctx.shadowColor = "#ffffff"; ctx.shadowBlur = 12;
    ctx.beginPath(); ctx.arc(q.x, q.y, 9, 0, Math.PI * 2); ctx.stroke(); ctx.shadowBlur = 0;
  }
  ctx.globalAlpha = 1; ctx.lineWidth = 1;
}

// which day a node belongs to (hubs and their bursts are added in day order)
const dayOfNode = new Int16Array(nodes.length);
{ let d = 0; nodes.forEach((n, i) => { if (n.hub) d = n.hub; if (n.star) d = 0; dayOfNode[i] = n.star ? 0 : d; }); }
const nodeDay = (i) => dayOfNode[i];

function drawStar(x, y, r, t) {
  ctx.save(); ctx.translate(x, y); ctx.rotate(Math.sin(t * 0.5) * 0.08);
  ctx.shadowColor = "#ffd36b"; ctx.shadowBlur = 40;
  const g = ctx.createRadialGradient(0, -r * 0.2, 0, 0, 0, r);
  g.addColorStop(0, "#fff8dc"); g.addColorStop(1, "#ffc233");
  ctx.fillStyle = g; ctx.beginPath();
  for (let k = 0; k < 10; k++) {
    const a = -Math.PI / 2 + (k * Math.PI) / 5, rr = k % 2 ? r * 0.42 : r;
    ctx.lineTo(Math.cos(a) * rr, Math.sin(a) * rr);
  }
  ctx.closePath(); ctx.fill(); ctx.restore();
}

// the string of lights along the top of the page
function drawGarland() {
  const svg = $("garland"), n = Math.max(8, Math.round(W / 70)), cols = ["#ff4d5e", "#ffd36b", "#4fe39a", "#8fd8ff", "#ff8ad8"];
  svg.setAttribute("viewBox", `0 0 ${W} 30`);
  let path = `M0 4`, bulbs = "";
  for (let k = 0; k < n; k++) {
    const x0 = (k * W) / n, x1 = ((k + 1) * W) / n, xm = (x0 + x1) / 2;
    path += ` Q${xm} 22 ${x1} 4`;
    const c = cols[k % cols.length];
    bulbs += `<g class="bulb" style="animation-delay:${(k % 7) * 0.31}s"><rect x="${xm - 1.5}" y="11" width="3" height="3" fill="#2b3a2f"/>
      <ellipse cx="${xm}" cy="18" rx="3.4" ry="5" fill="${c}" style="filter:drop-shadow(0 0 5px ${c})"/></g>`;
  }
  svg.innerHTML = `<path d="${path}" fill="none" stroke="#1e3326" stroke-width="1.5"/>${bulbs}`;
}

// ---------- inspecting the graph: hover, click, X-ray ----------
let sel = null, hover = null, xray = false;     // sel / hover: { kind: "node", i } or { kind: "rel", k }
const CAPTION_KEYS = ["name", "key", "id", "value", "v", "pos", "i", "c", "k", "day"];
function caption(i) {
  const v = G.data[i], p = v.props;
  const key = CAPTION_KEYS.find((k) => k in p && typeof p[k] !== "object") ?? Object.keys(p).find((k) => typeof p[k] !== "object");
  return `:${v.labels[0] ?? ""}${key != null ? ` ${key}=${short(p[key], 14)}` : ""}`;
}
const short = (v, n) => { const s = fmtVal(v); return s.length > n ? s.slice(0, n - 1) + "…" : s; };
function fmtVal(v, depth = 0) {
  if (v == null) return "null";
  if (typeof v === "object" && "$big" in v) return v.$big;
  if (typeof v === "string") return JSON.stringify(v.length > 80 ? v.slice(0, 80) + "…" : v);
  if (Array.isArray(v)) {
    if (depth > 1) return `[… ${v.length}]`;
    const head = v.slice(0, 8).map((x) => fmtVal(x, depth + 1)).join(", ");
    return `[${head}${v.length > 8 ? `, … ${v.length.toLocaleString("en-US")} items` : ""}]`;
  }
  if (typeof v === "object") {
    if (depth > 1) return "{…}";
    return `{${Object.entries(v).slice(0, 6).map(([k, x]) => `${k}: ${fmtVal(x, depth + 1)}`).join(", ")}}`;
  }
  return String(v);
}
function hitTest(x, y) {
  if (!G || G.fade < 0.5 || !G.pts.length) return null;
  let best = null, bd = 11;
  G.pts.forEach((q, i) => { if (q) { const d = Math.hypot(q.x - x, q.y - y); if (d < bd) { bd = d; best = { kind: "node", i }; } } });
  if (best) return best;
  bd = 5;
  G.edges.forEach(([a, b], k) => {
    const p = G.pts[a], q = G.pts[b]; if (!p || !q) return;
    const dx = q.x - p.x, dy = q.y - p.y, l2 = dx * dx + dy * dy || 1;
    const t = Math.max(0, Math.min(1, ((x - p.x) * dx + (y - p.y) * dy) / l2));
    const d = Math.hypot(p.x + t * dx - x, p.y + t * dy - y);
    if (d < bd) { bd = d; best = { kind: "rel", k }; }
  });
  return best;
}
const props = (p) => {
  const e = Object.entries(p);
  return e.length ? `<table>${e.map(([k, v]) => `<tr><th>${esc(k)}</th><td>${esc(fmtVal(v))}</td></tr>`).join("")}</table>`
    : `<div class="none">no properties</div>`;
};
const nodeChip = (i) => `<button class="nref" data-node="${i}"><i style="background:${G.color[i]}"></i>${esc(caption(i))}</button>`;
function renderInspector() {
  const el = $("inspect");
  if (!sel || !G) { el.hidden = true; return; }
  let html;
  if (sel.kind === "node") {
    const v = G.data[sel.i], rels = G.adj[sel.i];
    html = `<div class="ihead">${v.labels.map((l) => `<span class="lab" style="border-color:${G.color[sel.i]};color:${G.color[sel.i]}">:${esc(l)}</span>`).join(" ") || "<span class='lab'>no label</span>"}
        <span class="iid">node ${esc(String(v.id))}</span></div>
      ${props(v.props)}
      <div class="isub">${rels.length} relationship${rels.length === 1 ? "" : "s"} drawn</div>
      <div class="irels">${rels.slice(0, 14).map((k) => {
        const [a, b] = G.edges[k], out = a === sel.i;
        return `<div><button class="rref" data-rel="${k}" style="color:${G.ecolor[k]}">${out ? "" : "&lt;"}-[:${esc(G.rels[k].type)}]-${out ? "&gt;" : ""}</button> ${nodeChip(out ? b : a)}</div>`;
      }).join("")}${rels.length > 14 ? `<div class="none">… ${rels.length - 14} more</div>` : ""}</div>`;
  } else {
    const r = G.rels[sel.k], [a, b] = G.edges[sel.k];
    html = `<div class="ihead"><span class="lab" style="border-color:${G.ecolor[sel.k]};color:${G.ecolor[sel.k]}">[:${esc(r.type)}]</span>
        <span class="iid">relationship ${esc(String(r.id ?? ""))}</span></div>
      <div class="irels"><div>${nodeChip(a)}</div><div class="arrow" style="color:${G.ecolor[sel.k]}">-[:${esc(r.type)}]-&gt;</div><div>${nodeChip(b)}</div></div>
      ${props(r.props)}`;
  }
  el.innerHTML = `<button class="iclose" title="Close (Esc)">×</button>${html}`;
  el.hidden = false;
}
$("inspect").addEventListener("click", (e) => {
  if (e.target.closest(".iclose")) { sel = null; renderInspector(); return; }
  const n = e.target.closest("[data-node]"), r = e.target.closest("[data-rel]");
  if (n) { sel = { kind: "node", i: +n.dataset.node }; renderInspector(); }
  else if (r) { sel = { kind: "rel", k: +r.dataset.rel }; renderInspector(); }
});
function showTip(x, y) {
  const tip = $("tip");
  if (!hover || sel) { tip.hidden = true; return; }
  tip.innerHTML = hover.kind === "node"
    ? `<b style="color:${G.color[hover.i]}">${esc(caption(hover.i))}</b><span>click for properties</span>`
    : `<b style="color:${G.ecolor[hover.k]}">[:${esc(G.rels[hover.k].type)}]</b><span>${esc(caption(G.edges[hover.k][0]))} → ${esc(caption(G.edges[hover.k][1]))}</span>`;
  tip.hidden = false;
  tip.style.left = `${Math.min(x + 14, innerWidth - tip.offsetWidth - 8)}px`;
  tip.style.top = `${y + 14}px`;
}
function setXray(on = !xray) {
  xray = on;
  $("xr").setAttribute("aria-pressed", xray);
  if (xray) pause(true);
  // closer in X-ray, so the captions have room
  if (steps[cur].kind === "day") want.dist = xray ? 250 : 430;
}
$("xr").onclick = () => setXray();

// ---------- start ----------
resize();
const h0 = location.hash.slice(1);
const startAt = h0 === "end" ? steps.length - 1 : Math.max(0, steps.findIndex((s) => s.day === +h0));
cur = startAt; renderStep(); focusCamera();
Object.assign(cam, { ...want, t: [...want.t], dist: want.dist * 1.6 });
$("loading").remove();
addEventListener("hashchange", () => {
  const h = location.hash.slice(1), i = h === "end" ? steps.length - 1 : steps.findIndex((s) => s.day === +h);
  if (i >= 0 && i !== cur) go(i);
});
requestAnimationFrame(frame);
