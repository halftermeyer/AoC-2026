# AoC-2026: Advent of Code in pure Cypher, on Relate by Neo4j

Same rule as [AoC-2025](https://github.com/halftermeyer/AoC-2025): every puzzle is solved in Cypher only.
This year the engine is [Relate](https://relatedb.ai), Neo4j's embedded graph database: no server,
and the same Cypher runs in the terminal, in Python and **in the browser** (WebAssembly).

**Try it: https://halftermeyer.github.io/AoC-2026/**

## Setup

```bash
tools/setup.sh          # Relate CLI + Python wheel + Claude Code skill + web build
```

## Daily loop

```bash
uv run aoc.py new 1      # creates solutions/2026/day01.cypher + examples/day01.txt
uv run aoc.py 1 -e       # run on the example (-e 2: a second example, examples/day01-2.txt)
uv run aoc.py fetch 1    # download your input (AOC_SESSION=... in .env)
uv run aoc.py 1          # run on your input
```

`$data` is the input. Statements end with `;` at the end of a line. Extra parameters go in header lines:
`// @params {iter: 1000}` (real input), `// @example-params {iter: 10}` and `// @example2-params {...}`.
A parameter the code uses but nobody set is bound to `null`.
A file that uses a Relate preview feature says so: `// @preview local-callables` (comma-separated).

**Exploratory variants** sit next to a day as `dayNN.<name>.cypher`: another model of the puzzle, a preview
feature, an idea that only works on the examples. `uv run aoc.py 2 --variant local-callables` runs one. In the page,
**Explore** shows them and runs everything with all of Relate's preview features on.

Keep the graph to explore it: `uv run aoc.py 1 --db .db/d01` then `relate -d .db/d01`.

Checks:

```bash
node tools/wasm_run.mjs 2025 9         # same run on the browser engine (catches browser-only limits)
uv run tools/check_all.py 2025         # every day, both engines, against the answers AoC accepted from you
```

## Web page

`web/` is a static page that runs the solutions in the visitor's browser with Relate WASM:

- pick a day, edit the Cypher, run it on the example(s) or on **your input**, which never leaves the tab;
- any Advent of Code day without a solution here (`#2022/17`, the day you're on) opens as a **workbench**:
  a starter query, your example and your input, all kept in your browser;
- get your input in by dropping `input.txt` on the box, picking a file, or with the **AoC → Cypher**
  bookmarklet (drag it to your bookmarks bar, click it on a puzzle page of adventofcode.com);
- edit the **Parameters** (a Cypher map bound next to `$data`);
- see each statement's rows, the graph the run left behind (laid out by layer when nodes have a `layer`),
  and query it;
- 2025 day 11: pick the stopovers by clicking devices in the graph, with a live check of each set;
- pick the **Relate version** next to the title: the bundled one, or any published `@relate/relate-wasm`
  (loaded from jsDelivr), to see what each release fixed or broke (`#2026/5?relate=1.3.0` links to one);
- **Explore** mode: the days' exploratory variants and Relate's preview features (a link like `#2026/2/local-callables`
  opens a variant directly).

```bash
python3 tools/build_web.py && python3 -m http.server -d web 8000   # http://localhost:8000
```

Pushing to `main` publishes it with GitHub Pages. Puzzle inputs are never bundled.

## 2025, ported

Every 2025 solution runs in `solutions/2025/` and matches the accepted answers on both engines. Changes from the
[original README](https://github.com/halftermeyer/AoC-2025):

- Days 4, 5: the optional GDS alternatives are commented out (Relate has no GDS).
- Day 9: no long `->*` walks (they overflow the browser's WebAssembly stack), and `WITH` instead of `NEXT`
  where 246k rows carrying nodes are piped on (Relate's 256 MB per-value limit).
- Day 10: part 2 rejects non-integer pivot values (a bug in the original, fixed upstream too).
- Day 11: runs without stopovers, explains how they are chosen (layers, waists), and has the part 2 example.
- Day 12: returns a `part1` column.

## Earlier years, ported

Solutions from [adventofcode](https://github.com/halftermeyer/adventofcode),
[AoC2021WithCypher](https://github.com/halftermeyer/AoC2021WithCypher),
[AoC-2022-cypher](https://github.com/halftermeyer/AoC-2022-cypher) and
[AoC-2023](https://github.com/halftermeyer/AoC-2023), run on Relate to see where it differs from Neo4j:

- 2015-2018 were written for Neo4j in pure CYPHER 25: most run unchanged.
- 2021-2023 used APOC, GDS and Python: ported as faithfully as possible, with APOC/GDS replaced by Cypher 25.

Only days that match the accepted answers on both engines are in `solutions/` (and the page). The 9 that don't
(memory, time or the browser's stack) are kept in `relate-feedback/not-in-app/`. What we learned is in
[relate-feedback/FEEDBACK-2015-2023.md](relate-feedback/FEEDBACK-2015-2023.md).

## Test corpus for Relate and Neo4j

[corpus/](corpus/README.md) turns everything above into tests: one case per finding of the
[Relate feedback](relate-feedback/FEEDBACK-2015-2023.md) (query + the expected rows, from Neo4j 2026.10.2), and every
solved day, run on your own input against the answers Advent of Code accepted from you (inputs never leave your
machine). `uv run corpus/run.py cases` runs the cases on Relate native and WASM; the page's footer has it as a zip.

## Relate vs Neo4j

- No APOC procedures and no GDS. Cypher 25 has native equivalents for the usual APOC helpers
  (`coll.*`, `string.*`, conditional `WHEN … THEN … ELSE`, `CALL { … } IN TRANSACTIONS`).
- Explicit hop bounds are capped at 500. `aoc.py` raises the cap to 2000 (the maximum); the browser build cannot
  raise it.
- No write before `CALL { … } IN TRANSACTIONS` in the same statement: seed in a separate statement first.
  The `range(1, 1_000_000) … ON ERROR BREAK` fixed-point trick is fine.
- No `:param` lines: inputs are passed as parameters by the runner.
- In solutions meant for the browser, avoid long `->*` walks followed by another hop (the WebAssembly stack
  overflows from ~250 hops in Chrome), and prefer `WITH` to `NEXT` for large row sets carrying nodes.
