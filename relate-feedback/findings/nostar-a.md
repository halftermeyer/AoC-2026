# New solutions, days without accepted answers (agent nostar-a): 2015 d22 p2, d24; 2021 d19, d23, d24, d25

Runs were one at a time through watch.sh (1500 MB, 300 s); answers submitted with tools/submit.py only after the
example passed and native and WASM gave the same value on the real input.

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions (answer: result) | approach (one line) |
|---|---|---|---|---|---|---|
| 2015 d22 | ok (2 examples, p1 226 / 641; no p2 example) | ok / ok | ok / ok | 0.9 s / 2 s | p1 already accepted; p2 1937: right | rounds of (player turn, boss turn) over :S state nodes, cheapest spend per state kept, pruned against the best win (fixed-point loop) |
| 2015 d24 | ok (99 / 44) | ok / ok | ok / ok | 2.5 s / 4.8 s | p1 10439961859: right; p2 72050269: right | k = 1, 2, ...: k-subsets reaching the target built index by index with suffix-sum pruning, min product among those whose leftovers hold a target-weight subset (subset-sum table) |
| 2021 d19 | ok (79 / 3621) | ok / ok | ok / ok | 3.4 s / 6.5 s | p1 419: right; p2 13210: right | :Scanner nodes, candidate overlaps from >= 66 shared squared distances, BFS alignment from scanner 0 trying 24 rotations and counting offsets (>= 12) |
| 2021 d23 | ok (12521 / 44169) | ok / ok | ok / ok | 18.8 s / 28 s | p1 10607: right; p2 59071: right | one node per state string (hallway + rooms), label-correcting rounds on the changed frontier, MERGE by key, pruned by the goal's energy |
| 2021 d24 | ok (made-up 14-block program) | ok / ok | ok / ok | 0.0 s / 0.05 s | p1 91699394894995: right; p2 51147191161261: right | push/pop pairing of the 14 blocks gives digit_j = digit_i + C_i + B_j; an ALU interpreter in a reduce checks z = 0 for both answers |
| 2021 d25 | ok (58) | ok / - | ok / - | 7.4 s / 13.4 s | p1 419: right (p2 not submitted, free star) | row strings: east herd = replace('>.', '.>') + wrap; south herd = same on the transposed columns; reduce until nothing moves |

All six days are in solutions/<year>/; none went to not-in-app.

## New findings

None. Everything I needed behaved like Neo4j; the only error met was `LET cannot rebind` (2015 d24, `LET w = ...`
twice), which is standard Cypher 25 behaviour, not a Relate difference.

Known limits designed around (already reported): no bitwise operators (2021 d24 uses only + * / % =), the CREATE
then MERGE >1,024-row duplication (2021 d23 uses MERGE only in the loop, the start state is created in its own
statement), AND/OR not short-circuiting (2021 d25 / d24 guards only use expressions that cannot fail).

Notes for the Relate team (worked well, for the record):
- `coll.flatten(list, depth)` with depth 3 (2021 d23 move generation) works as in Neo4j.
- `replace()` replaces non-overlapping occurrences left to right, as in Neo4j / Java, which the 2021 d25 herd move
  relies on (`'>>.'` -> `'>.>'`).
- `MERGE ... ON CREATE SET` inside `CALL { } IN TRANSACTIONS OF 1 ROW` over every reachable state (2021 d23, both
  parts in one database) peaks at ~560 MB.
