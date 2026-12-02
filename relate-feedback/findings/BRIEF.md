# Porting brief: old AoC Cypher solutions to Relate 1.5.0 (for Relate team feedback)

## Goal
The main goal is FEEDBACK FOR THE RELATE TEAM (Relate = Neo4j's embedded Rust graph DB, Cypher 25).
Port old Neo4j solutions as FAITHFULLY as possible, so we find where Relate differs from Neo4j or breaks.
Working solutions that go into the app are a bonus. Do not "polish around" a problem: when something
fails, isolate it, write a minimal repro, then work around it.

## Where things are
- Repo: ~/Documents/AoC-2026 (read CLAUDE.md and the "Relate vs Neo4j" section of README.md first).
- Style references (ported 2025 solutions): solutions/2025/day09.cypher, day10.cypher, day11.cypher, day05.cypher.
  Note the fixed-point loop idiom (UNWIND range(1,1_000_000) ... CALL {...} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK, a 1/0 to stop) and the `// @params` / `// @example-params` headers.
- Original solutions (read-only clones): /private/tmp/claude-502/-Users-pierrehalftermeyer-Documents-cc-sessions-workdirs-accounts/1449bac2-0723-42e8-bc88-936ffb36aa41/scratchpad/old/
  (AoC2021WithCypher, AoC-2022-cypher, AoC-2023 notebooks).
- Puzzle text (HTML, for the examples): inputs/<year>/pages/dayNN.html. Real inputs: inputs/<year>/dayNN.txt.
  Accepted answers: inputs/<year>/answers.json ({"day": [part1, part2]}).
  NEVER copy input content anywhere (not in solutions, findings, repros or your report). AoC forbids publishing inputs.

## What to produce, per day
1. solutions/<year>/dayNN.cypher in the repo's format: header lines
   `// Advent of Code <year> - Day N: <title>  (ported from github.com/halftermeyer/<repo>)` and the puzzle URL;
   `$data` is the input (no LOAD CSV, no :param); statements end with `;` at end of line; answers are columns
   named part1 / part2. Example params via `// @example-params {...}` when the puzzle uses different constants.
   A preview feature is allowed with `// @preview name` (say so in findings).
2. solutions/<year>/examples/dayNN.txt from the puzzle page (and dayNN-2.txt if part 2 has its own example).
3. Findings appended to YOUR findings file (path given in your task).

## Port rules (faithful first)
- Keep the original's model and query shapes. Replace only what Relate lacks:
  APOC helpers -> Cypher 25 natives (coll.*, string.*, list comprehensions, reduce); apoc.periodic.iterate/commit
  -> CALL {...} IN TRANSACTIONS or the fixed-point loop; apoc.cypher.run(many) -> plain statements;
  apoc.nodes.link -> UNWIND range + CREATE; LOAD CSV -> split($data, '\n'); GDS -> your own Cypher (BFS /
  Dijkstra-like fixed-point loop) or skip with a note.
- Only rewrite the approach (2025 style) when the faithful port cannot run on Relate; record why in findings.
- Must also run on the WASM engine (browser): explicit hop bounds <= 500; avoid long ->* walks followed by
  another hop (known WASM stack overflow); prefer WITH to NEXT for big row sets carrying nodes.
- Effort cap: about 30 minutes per day. If a day is not portable in that time, stop, record why, move on.

## How to run (ONE run at a time, always through the watchdog)
  cd ~/Documents/AoC-2026
  relate-feedback/watch.sh 1500 300 uv run aoc.py <year> <day> -e      # example (native)
  relate-feedback/watch.sh 1500 300 uv run aoc.py <year> <day>         # real input (native)
  relate-feedback/watch.sh 1500 300 node tools/wasm_run.mjs <year> <day> [-e]   # browser engine
  watch.sh kills the run above 1.5 GB RAM or 300 s. If it kills a run, do NOT retry bigger: shrink the case,
  record the finding. Never run tools/check_all.py. Never run two engines or two days at the same time.
  For small repros: relate-feedback/run_native.py <file.cypher> [paramsJSON] and relate-feedback/run_wasm.mjs.
  Neo4j comparison (optional, READ-ONLY): if a tool named mcp__neo4j-mcp__read-cypher is available you may run
  pure expressions / UNWIND-based queries there to see what Neo4j 5 returns. Never write to it.

## Already known (do not re-report)
WASM stack overflow on ->* walk + hop; NEXT 256 MB single-value limit (native); SHORTEST 1 + REPEATABLE ELEMENTS
+ WHERE returns nothing; RELATE_MAX_TRAVERSAL_DEPTH max 2000 (500 in WASM); WriteBeforeCallInTransactions
message; no APOC procedures, no GDS, no CHEAPEST/weighted shortest path.

## Findings file format (markdown)
Start with a status table: | day | example | native p1/p2 vs accepted | wasm p1/p2 | time | notes |
Then one section per finding:
  ### <short title>
  - category: bug | wrong result | crash | performance | error message | missing feature | wasm-only | docs
  - days: <year> day N
  - repro: a minimal SELF-CONTAINED Cypher snippet (synthetic data only)
  - observed / expected (and Neo4j's behaviour if you checked)
  - workaround used
Missing-feature findings: list each APOC/GDS call you had to replace and with what, once per kind (it tells the
Relate team which helpers people reach for).

## Do not
- Commit, push, or touch git state. Edit aoc.py, tools/, web/ or other days' files. If the runner needs a change,
  say so in your report instead.
- Run anything heavy in parallel, or exploratory queries without the watchdog.

## Final report (your last message, short)
The status table, the 3-5 most important findings (one line each), and anything you could not port and why.

## Addendum: the CYPHER 25 years (2015-2018, repo "adventofcode")
Source: /private/tmp/claude-502/-Users-pierrehalftermeyer-Documents-cc-sessions-workdirs-accounts/1449bac2-0723-42e8-bc88-936ffb36aa41/scratchpad/old/adventofcode/<year>/dayNN/
(solution.cypher, or part1.cypher + part2.cypher; README.md per day). These were written for Neo4j 2025 in
pure CYPHER 25 with $data, no APOC, so they are the best test of Relate: FIRST run each file UNCHANGED
(only add the repo header lines and merge part1/part2 into one file). Every change you then have to make is a
finding by definition (Relate differs from Neo4j), unless the original is itself wrong. Record the original
failing statement shape in the repro. Some days use :param or LOAD CSV anyway: replace those as in the brief.
Accepted answers exist for every day in inputs/<year>/answers.json (2018 day 9: none, skip it).
