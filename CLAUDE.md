# AoC-2026

Advent of Code 2026 solved in **pure Cypher** (CYPHER 25) on **Relate** (embedded, v1.6.0; `tools/setup.sh` installs it, `RELATE_VERSION=x.y.z` for another). No Python/JS logic
in solutions: host code only reads files and passes `$data`. Use the `relate` skill for Relate questions.

- Solutions: `solutions/<year>/dayNN.cypher`, examples in `solutions/<year>/examples/`, inputs in `inputs/` (gitignored, never commit or bundle them).
- Run: `uv run aoc.py <day> -e` (example) / `uv run aoc.py <day>`. Statements end with `;` at end of line.
  Answers are columns named `part1` / `part2` on the first row.
- Header params: `// @params {...}` and `// @example-params {...}` (Cypher map literals).
- `// @relate 1.5.0` pins a file to one Relate version (`day08.paths`: its previews are hidden from 1.6.0). `aoc.py`
  and `wasm_run.mjs` refuse it on another version (`RELATE_WASM_PKG=<dir>` points the WASM runner at another package);
  the app offers to switch.
- Solutions must also run in the browser (`web/`, Relate WASM): keep explicit hop bounds ≤ 500, no APOC/GDS,
  no write before `CALL … IN TRANSACTIONS` in the same statement, no long `->*` walk followed by another hop.
  Check with `node tools/wasm_run.mjs <year> <day>` or `python3 tools/build_web.py` + the page.
- Before claiming a day works: example answer matches, then the real input.
- Relate gotchas: no `:param`; errors are DB-API exceptions (`ProgrammingError`, `DataError`, `OperationalError`);
  one writer per store (`--db` path is locked while open).
