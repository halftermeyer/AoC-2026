# New solutions, days without accepted answers (agent nostar-2017-a): 2017 d3, d7, d8, d12, d14, d15, d16, d17

Runs were one at a time through watch.sh (1500 MB, 300 s); answers submitted with tools/submit.py only after the
example passed and native and WASM gave the same value on the real input.

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions (answer: result) | approach (one line) |
|---|---|---|---|---|---|---|
| 2017 d3 | ok (1024: 31 / 1968; 747: p2 806) | ok / ok | ok / ok | 0.00 s / 0.04 s | p1 371: right; p2 369601: right | closed form on the ring (2k+1)^2; part 2 walks the spiral moves in a reduce, summing the 8 neighbours from a list of [x, y, v] |
| 2017 d7 | ok (tknk / 60) | ok / ok | ok / ok | 0.06 s / 0.22 s | p1 bpvhwhh: right; p2 256: right | (:Prog)-[:HOLDS]->(:Prog) graph; root = no incoming HOLDS; sub-tower totals via COLLECT over HOLDS*0..20; odd child of the lightest unbalanced program |
| 2017 d8 | ok (1 / 10) | ok / ok | ok / ok | 0.01 s / 0.06 s | p1 5752: right; p2 6366: right | interpreter in a reduce, registers in a list indexed by name position, running max |
| 2017 d12 | ok (6 / 2) | ok / ok | ok / ok | 0.14 s / 0.22 s | p1 283: right; p2 195: right | min-label propagation on adjacency lists to a fixed point; group of 0 and distinct labels |
| 2017 d14 | ok (8108 / 1242) | ok / ok | ok / ok | 4.5 s / 6.0 s | p1 8250: right; p2 1113: right | knot hash per row with the list kept rotated (slice reversal); 128x128 bit grid, min-label propagation for regions |
| 2017 d15 | ok (588 / 309) | ok / ok | ok / ok | 74 s / 105 s | p1 592: right; p2 320: right | 1000 x 1000 nested reduces over a [a, b, count(, pairs)] list state; part 2 advances each generator until it holds a multiple of 4 / 8, judges when both do |
| 2017 d16 | ok (baedc / ceadb, 5 programs, 2 dances) | ok / ok | ok / ok | 2.5 s / 3.8 s | p1 kpbodeajhlicngmf: right; p2 ahgpjdkcbfmneloi: right | dance in a reduce over parsed moves; part 2 repeats the dance until the line is back to the start (cycle c), answer = state after 1e9 % c dances |
| 2017 d17 | ok (638 / 1222153, checked by brute force in Python) | ok / ok | ok / ok | 0.08 s / 0.13 s | p1 926: right; p2 10150888: right | part 1 list insertion; part 2 tracks only pos and the value at index 1, jumping over runs of non-wrapping inserts (k = (v - pos - step - 1) / step + 1) |

All eight days are in solutions/2017/; none went to not-in-app. No wrong submissions.

## New findings

None. Everything needed behaved like Neo4j. Already-known limits designed around:
- no bitwise operators (2017 d14 knot hash XOR by 8-bit decomposition, as in d10);
- `head([x IN [expr] | ...])` bindings and map states are slow in hot `reduce` loops (FEEDBACK 3.7): 2017 d15 runs
  40M + ~40M generator steps, and a `[a, b, count]` list state with the products recomputed inline measured
  0.70 s per 1M steps vs 2.26 s for a map state with `head([..])` bindings (0.81 s for a map without bindings).
  That is what makes d15 fit (74 s native, 105 s WASM for both parts);
- quadratic list copies: 2017 d14 keeps the knot-hash list rotated so the current position is index 0, so a
  reversal is `reverse(l[0..len]) + l[len..]` and a move is a slice rotation (128 hashes x 1,280 rounds in 2.4 s),
  instead of day 10's per-element `l[0..i] + [x] + l[i+1..]` rebuild.

Notes for the Relate team (worked well, for the record):
- `COLLECT { MATCH (p)-[:HOLDS*0..20]->(d) RETURN sum(d.weight) }[0]` in a SET over every node (2017 d7).
- `coll.min`, `coll.distinct`, `coll.indexOf`, list equality `nl = s.lab` as a fixed-point test inside `reduce`
  (2017 d12, d14: 16,384-cell label propagation, ~1 s).
- Nested `reduce` of 60 x 1000 x 1000 steps with `CASE WHEN done THEN s` guards (2017 d15 part 2): no budget or
  memory issue (61 MB native).
