# New solutions, days without accepted answers (agent nostar-2017-a): 2017 d3, d7, d8, d12, d14, d15, d16, d17

Runs were one at a time through watch.sh (1500 MB, 300 s); answers submitted with tools/submit.py only after the
example passed and native and WASM gave the same value on the real input.

STATUS_TABLE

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
