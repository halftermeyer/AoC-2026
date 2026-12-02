# Brief: new Advent of Code solutions in pure Cypher 25 on Relate 1.5.0

## Goal
Fill the app: write NEW solutions for days that have none yet, in pure Cypher 25, that give the accepted
answers on Relate's native engine AND its WASM (browser) engine. Every Relate problem you hit is also
feedback for the Relate team: record it (see Findings).

## Read first
- ~/Documents/AoC-2026/CLAUDE.md, README.md ("Relate vs Neo4j"), and relate-feedback/findings/BRIEF.md
  (the run rules, watch.sh, file format and the "Do not" list all apply here too).
- Style: solutions/2025/*.cypher, solutions/2015-2018/*.cypher (pure CYPHER 25, $data, reduce state, LET,
  fixed-point loops) and solutions/2026/day02.cypher.
- Known Relate limits to design around: relate-feedback/FEEDBACK-2015-2023.md (read its section titles at
  least): 1,000,000 nested evaluations per statement (CALL, FOREACH, EXISTS/COUNT; the 1/0 loop silently stops
  on it), 256 MB single-value limit (pass-through WITH / ORDER BY over ~2M rows, lists carried through ~400k
  rows, range() over 2^22), quadratic appends in reduce, ~1.1 KB per map and ~1.2 KB per node, CREATE then MERGE
  in one statement duplicates past 1,024 rows, WASM stack overflow on long var-length walks, hop bound 500 in
  WASM, no MD5 / bitwise operators / weighted shortest path.

## Inputs
Puzzle text: inputs/<year>/pages/dayNN.html (both parts are visible: you solved them). Real input:
inputs/<year>/dayNN.txt. Accepted answers: inputs/<year>/answers.json. Earlier solutions in other languages
may exist in /private/tmp/claude-502/-Users-pierrehalftermeyer-Documents-cc-sessions-workdirs-accounts/1449bac2-0723-42e8-bc88-936ffb36aa41/scratchpad/old/adventofcode/<year>/
(2023, 2024: Python + Neo4j notebooks): use them for ideas only. NEVER copy input content anywhere.

## Per day
- solutions/<year>/dayNN.cypher: header `// Advent of Code <year> - Day N: <title>` + puzzle URL; $data is the
  input; statements end with `;` at end of line; answer columns part1 / part2; `// @example-params {...}` when
  the example uses other constants than the real input (e.g. grid size, step counts).
- solutions/<year>/examples/dayNN.txt (and dayNN-2.txt when part 2 has its own example), from the puzzle page.
- Graphs are welcome where the puzzle is a graph (the page draws them), but a reduce/list solution is fine.
- Test: example first, then real input, native then WASM, ONE run at a time through relate-feedback/watch.sh
  (1500 MB, 300 s). A day goes into solutions/ only if it passes both engines on the real input. If it can't
  (after about 45 minutes of effort), put the best attempt in relate-feedback/not-in-app/<year>/ with a header
  comment saying why.

## Findings
Append NEW Relate issues (not already in FEEDBACK-2015-2023.md) to the findings file named in your task, in the
BRIEF.md format, with a minimal synthetic repro. Start the file with a status table:
| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | approach (one line) |

## Final message
The status table, new findings (one line each), and the days left in not-in-app with the reason.

## Addendum: days WITHOUT accepted answers (you submit them)
Some of your days have no accepted answer yet (answers.json lists [] or only part 1), and the puzzle page only
shows part 1 until part 1 is accepted. The owner authorized submitting answers. Procedure, per day:
1. Solve part 1. It must give the puzzle's example answer(s) on native AND WASM, then run on the real input on
   both engines and give the SAME value on both.
2. Submit it: `uv run tools/submit.py <year> <day> 1 <answer>` (ONLY this tool: it serializes submissions across
   agents, waits >= 2 min between them and honours AoC's waits; it blocks while waiting, that's expected; run it
   in the foreground with a long timeout, up to 10 min). Exit 0 = right: the page in inputs/<year>/pages/ now
   has part 2's text and answers.json has the part 1 answer. Exit 1 = wrong (the output says too high/low):
   rethink, fix, and submit a DIFFERENT answer only after the solution passes the example again; at most 3
   wrong submissions per part, then stop and leave the day in not-in-app. Exit 3 = throttled: just run it again.
   Exit 2 = refused (duplicate or already accepted): read the message.
3. Then part 2 the same way (level 2).
4. A day goes into solutions/ when both parts are accepted and pass both engines (day 25: part 1 only; its part 2
   is a free star once all other days of the year are done, never submit it).
Never submit for 2026. Never submit anything you have not run. Never write submissions by hand (no curl).
