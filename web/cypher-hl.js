// Tiny Cypher 25 syntax highlighter, no dependency.
// highlight(src) -> HTML; attach(textarea) draws the highlighted code under a transparent textarea,
// so typing, selection, undo and Cmd+Enter stay the browser's own.

const KEYWORDS = new Set(`
  MATCH OPTIONAL WHERE RETURN WITH UNWIND AS CREATE MERGE SET DELETE DETACH NODETACH REMOVE CALL YIELD
  ORDER BY ASC ASCENDING DESC DESCENDING SKIP OFFSET LIMIT UNION ALL DISTINCT CASE WHEN THEN ELSE END
  AND OR XOR NOT IN IS NULL TRUE FALSE STARTS ENDS CONTAINS EXISTS COUNT COLLECT
  CYPHER LET FILTER NEXT FINISH USE INSERT TRANSACTIONS CONCURRENT OF ROW ROWS ON ERROR BREAK CONTINUE FAIL
  REPORT STATUS SHORTEST ANY REPEATABLE ELEMENT ELEMENTS DIFFERENT RELATIONSHIP RELATIONSHIPS
  ACYCLIC WALK TRAIL PATH PATHS GROUP GROUPS SEARCH INDEX CONSTRAINT FOR REQUIRE UNIQUE NODE KEY IF
  POINT TEXT RANGE VECTOR FULLTEXT DROP SHOW
  DEFINE FUNCTION PROCEDURE`.trim().split(/\s+/));
// keywords that are also functions when followed by "("
const FUNC_TOO = new Set(["COUNT", "COLLECT", "ALL", "ANY", "EXISTS", "FILTER", "POINT", "RANGE"]);

const esc = (s) => s.replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));
const span = (cls, s) => `<span class="hl-${cls}">${esc(s)}</span>`;

// one pass, longest-first alternatives; anything unmatched is plain text
const TOKEN = new RegExp([
  String.raw`(?<cmt>//[^\n]*)`,
  String.raw`(?<str>'(?:[^'\\\n]|\\.)*'?|"(?:[^"\\\n]|\\.)*"?)`,
  String.raw`(?<bq>\x60[^\x60\n]*\x60?)`,
  String.raw`(?<param>\$[A-Za-z_]\w*)`,
  // ":Label", ":TYPE", ":A|B" right after a variable, "(" or "[" (a map's "key: value" has a space)
  String.raw`(?<label>(?<=[\w(\[]):[A-Za-z_]\w*(?:[|&][A-Za-z_]\w*)*)`,
  String.raw`(?<num>\b\d[\d_]*(?:\.\d+)?(?:[eE][+-]?\d+)?\b)`,
  String.raw`(?<word>[A-Za-z_][\w]*(?:\.[A-Za-z_]\w*)*)`,
].join("|"), "g");

export function highlight(src) {
  let out = "", last = 0;
  for (const m of src.matchAll(TOKEN)) {
    out += esc(src.slice(last, m.index));
    last = m.index + m[0].length;
    const g = m.groups, t = m[0];
    if (g.cmt) out += span(/^\/\/\s*@/.test(t) ? "meta" : "cmt", t);
    else if (g.str) out += span("str", t);
    else if (g.bq) out += span("label", t);
    else if (g.param) out += span("param", t);
    else if (g.label) out += ":" + span("label", t.slice(1));
    else if (g.num) out += span("num", t);
    else out += word(src, last, t);
  }
  return out + esc(src.slice(last));
}

function word(src, end, t) {
  const up = t.toUpperCase();
  const call = /^\s*\(/.test(src.slice(end, end + 40));
  if (KEYWORDS.has(up) && !(call && FUNC_TOO.has(up))) {
    // CALL (x) { } and CASE ... are clauses even before "(": only FUNC_TOO words turn into functions
    return span("kw", t);
  }
  if (call) return span("fn", t);
  return esc(t);
}

// Draw highlighted code under a textarea. Copies its metrics so both layers line up exactly.
export function attach(ta) {
  const wrap = document.createElement("div");
  wrap.className = "cyed";
  const pre = document.createElement("pre");
  pre.setAttribute("aria-hidden", "true");
  ta.before(wrap);
  wrap.append(pre, ta);
  ta.classList.add("cyed-ta");

  const sync = () => {
    const cs = getComputedStyle(ta);
    for (const p of ["font", "padding", "lineHeight", "letterSpacing", "tabSize", "whiteSpace", "wordBreak", "overflowWrap"])
      pre.style[p] = cs[p];
  };
  const render = () => {
    pre.innerHTML = highlight(ta.value) + "\n";
    pre.scrollTop = ta.scrollTop;
    pre.scrollLeft = ta.scrollLeft;
  };
  ta.addEventListener("input", render);
  ta.addEventListener("scroll", () => { pre.scrollTop = ta.scrollTop; pre.scrollLeft = ta.scrollLeft; });
  new ResizeObserver(() => { sync(); render(); }).observe(ta);

  // the page also sets .value from code (day change, reset, picker): re-render then too
  const proto = Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype, "value");
  Object.defineProperty(ta, "value", {
    get() { return proto.get.call(this); },
    set(v) { proto.set.call(this, v); render(); },
  });
  sync();
  render();
}
