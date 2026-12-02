
## 2022

Rewrites (2025 style, pure CYPHER 25, no nodes) of the five 2022 days that failed as faithful ports. All moved into
the app (`solutions/2022/day09/15/19/23/24.cypher`), originals removed from `not-in-app/2022/`.

| day | example | native p1/p2 vs accepted | wasm p1/p2 | time (native / wasm) | notes |
|---|---|---|---|---|---|
| 9 | ok (13 / 1, ex. 2: 36) | ok / ok | ok / ok | 0.4 s / 0.6 s | rope = list of 10 pairs folded by reduce; trails collected per 500-step chunk |
| 15 | ok (26 / 56000011) | ok / ok | ok / ok | 0.02 s / 0.04 s | p1 interval merge; p2 intersections of the diamonds' r+1 boundary lines |
| 19 | ok (33 / 3472) | ok / ok | ok / ok | 1.3 s / 2.1 s | search on "next robot to build" + caps + obsidian-only upper bound, reduce per blueprint |
| 23 | ok (110 / 20) | ok / ok | ok / ok | 24 s / 36 s | elves as list of rows of x; `x IN row` tests; collisions only from opposite sides |
| 24 | ok (18 / 54) | ok / ok | ok / ok | 12 s / 17 s | boolean list of reachable cells per minute; blizzards by modular lookup in the start map |

### AND (and OR) evaluate both operands: a guard on the left does not protect the right side
- category: wrong result / bug (error instead of a value)
- days: 2022 day 19 (rewrite: `[st IN states WHERE st IS NOT NULL AND <reduce over range(st[0] + 1, tt)>]`)
- repro:
  ```cypher
  WITH 0 AS x RETURN x = 1 AND 1/x > 0 AS r;                       // DataError: / by zero
  WITH 0 AS x RETURN x = 0 OR 1/x > 0 AS r;                        // DataError: / by zero
  RETURN [x IN [null, 1] WHERE x IS NOT NULL AND size(range(x, 2)) > 0] AS r;
  // DataError: InvalidArgumentType: range() start
  UNWIND [null, 1] AS x WITH x WHERE x IS NOT NULL AND size(range(x, 2)) > 0 RETURN collect(x) AS r;  // same
  RETURN false AND size(range(null, 2)) > 0 AS r;                  // false (a constant left side is folded)
  WITH 0 AS x RETURN CASE WHEN x = 1 THEN 1/x ELSE 0 END AS r;     // 0 (CASE is lazy)
  ```
- observed: native and WASM evaluate the right operand even when the left one already decides the result
  (false for AND, true for OR), so any error there fails the whole statement.
- expected: Neo4j 5 (checked) returns `false`, `[1]`, `false` for the first three shapes: it short-circuits. The
  `x IS NOT NULL AND f(x)` guard is a very common idiom in WHERE clauses and list filters.
- workaround used: filter the nulls in a separate comprehension first (or use `CASE WHEN guard THEN ... END`).

### Note: what made the rewrites fast (no finding)
- Lists of small integer lists (states, rows, [x, y] pairs) as reduce accumulators stayed cheap: day 19 holds
  the frontier of 8-integer states per generation within 91 MB peak RSS native (129 MB WASM, example part 2); maps
  were only used for the small reduce state.
- Per-element work stays in native list operations where possible: `x IN list`, `coll.indexOf`, `coll.distinct`,
  `coll.flatten`, list indexing. Day 23 runs ~1,000 rounds of 2,500 elves at ~24 ms per round (native).
- A reduce over a generous fixed range with a `CASE WHEN s.done THEN s` no-op is a cheap bounded loop (day 23:
  2,000, day 24: 5,000 iterations) and avoids the 1/0 loop and its nested-evaluation budget entirely.

## 2021 / 2023

Rewrites in the 2025 style (lists, compact models, fixed-point loops) of days that did not pass both engines as
faithful ports. All runs through `watch.sh 1500 300`, one at a time; times are the whole file.

| day | example | native p1/p2 vs accepted | wasm p1/p2 | time (native / wasm) | notes |
|---|---|---|---|---|---|
| 2021 5 | ok (5 / 12) | ok / ok | ok / ok | 0.2 s / 0.5 s | no graph: each line expanded with range(), overlaps counted by grouping on the point |
| 2023 16 | ok (46 / 51) | ok / ok | ok / ok | 8.7 s / 17 s | beam chains by pointer jumping in lists, ~2.4k :Stop nodes, REACH closure loop from the ~400 first stops; peak ~200 MB |
| 2023 17 | ok (102 / 94) | ok / ok | ok / ok | 7.1 s / 14 s | ~40k (cell, axis) :State nodes, moves packed in an int list, Dial's algorithm with the loop index as distance; peak ~540 MB |
| 2023 23 | ok (94 / 154) | ok / ok | ok / ok | 24 s / 38 s | corridors contracted by pointer jumping in lists; layered DP over (junction, bitmask) stored as int lists on 72 :J nodes; peak ~0.95 GB native, 620 MB WASM |

### Overwriting a large list property keeps every old value (memory grows ~90 MB per overwrite of a 300k list)
- category: memory
- days: 2023 day 23 (the DP writes each junction's layer, up to 320k packed ints, once per round: ~0.95 GB peak
  native for ~2.6M states written in total, while the build and the per-round work stay under 100 MB)
- repro (native, `relate-feedback/run_native.py`):
  ```cypher
  CREATE (:L {l: []});
  MATCH (n:L) SET n.l = [x IN range(1, 300000) | x + 1];
  MATCH (n:L) SET n.l = [x IN range(1, 300000) | x + 2];
  // ... 10 such statements in all (same with UNWIND range(1, 10) AS round CALL (round) { MATCH (n:L)
  // SET n.l = [x IN range(1, 300000) | x + round] } IN TRANSACTIONS OF 1 ROW)
  MATCH (n:L) RETURN size(n.l) AS s;   // 300000
  ```
  | overwrites of the one property | peak RSS native |
  |---|---|
  | 10 separate statements | 927 MB (WASM: 486 MB) |
  | 10 rounds in one CiT | 927 MB |
  | 30 rounds in one CiT | killed at 1.7 GB |
  | 10 rounds building the same lists without writing them | 120 MB |
- observed: one node with one live list property, yet RSS grows by ~90 MB (~300 B per element) per overwrite, across
  statements as well as across inner transactions. Extends FEEDBACK 4.4 (~470 B per property write): here the
  retained cost scales with the size of the overwritten value, so a fixed-point loop that keeps its state in a list
  property (a natural replacement for APOC/GDS state) is bounded by the total size ever written, not the live size.
- expected: the old value freed once the overwrite commits (Neo4j: memory bounded by the store / page cache).
- workaround used: none needed on day 23 (fits under 1.5 GB); packing the state as plain integers rather than maps
  or nested lists keeps it at ~300 B per element.

### Notes (no new finding)
- 2021 day 5: the faithful port's whole grid and long NEXT_TO* walks are replaced by ~200k UNWIND rows grouped on
  an integer point key; streams without hitting the 256 MB value limit (computed `WITH`, then aggregation).
- 2023 day 16: `EXISTS { (f)-[:REACH]->(x) }` with both ends bound, ~230k REACH relationships, 55 rounds: 7 s native.
- 2023 day 17: `UNWIND range(0, 1_000_000) AS d` used directly as the Dijkstra distance (no :Clock node); the
  stop test reads the end states before the 1/0 so the loop breaks once an end state is settled.
- Porting note (Cypher semantics, not Relate): `MATCH ... WITH k, collect(x)` over zero rows returns zero rows
  (grouping key), so a `CASE WHEN size(list) = 0 THEN 1/0` stop test never fires and the loop runs all 1M rows
  (15 s on the day 23 example); `COUNT { ... } = 0` in the stop test fixes it.
- Chained comparisons (`0 <= r + dr < H`) and `split(string.join(lines, ''), '')` as a flat grid work as in Neo4j.
