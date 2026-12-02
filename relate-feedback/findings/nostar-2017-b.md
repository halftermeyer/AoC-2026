# New 2017 solutions without accepted answers (agent nostar-2017-b): days 18-25

All runs through `watch.sh 1500 300`, one at a time. Times are the whole file on the real input (native from
aoc.py, WASM from tools/wasm_run.mjs). Answers were submitted with tools/submit.py only after the example passed on
both engines and the real input gave the same value on both.

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions (answer: result) | approach (one line) |
|---|---|---|---|---|---|---|
| 18 | ok (4; p2 example: 3) | ok / ok | ok / ok | 3.4 s / 5.2 s | p1 7071: right; p2 8001: right | interpreter in an outer x inner reduce; p2 alternates the two programs one step at a time, queues as lists, stops when both are blocked |
| 19 | ok (ABCDEF / 38) | ok / ok | ok / ok | 0.11 s / 0.22 s | p1 KGPTMEJVS: right; p2 16328: right | walk the character grid in a reduce, turning at '+' towards the non-blank perpendicular neighbour |
| 20 | ok (0; p2 example: 1) | ok / ok | ok / ok | 7.7 s / 18 s | p1 150: right; p2 657: right | p1 closed-form distance at t = 100000; p2 integer roots of da t^2 + (2dv + da) t + 2dp = 0 for all 500k pairs, collisions replayed by tick |
| 21 | ok (12, 2 iterations) | ok / ok | ok / ok | 0.01 s / 0.03 s | p1 152: right; p2 1956174: right | 8 orientations per rule in key/value lists; state = [grid, count] list, split into 3x3 blocks with merged counts whenever it reaches 9x9 |
| 22 | ok (41 / 26 at 70 / 100 bursts; also 5587 / 2511944 at 10k / 10M) | ok / ok | ok / ok | 132 s / 171 s | p1 5565: right; p2 2511978: right | 600x600 grid of 2-bit cells packed 30 per integer; bursts run in a 64-integer window written back when the carrier leaves it |
| 23 | none in the puzzle | ok / ok | ok / ok | 0.32 s / 0.53 s | p1 6241: right; p2 909: right | p1 interpreter counting mul; p2 runs only the set-up code for b, c (step = last `sub b`) and counts composites by trial division |
| 24 | ok (31 / 19) | ok / ok | ok / ok | 7.3 s / 11.4 s | p1 1940: right; p2 1928: right | ports = nodes, components = relationships; trails from port 0, one CALL per 5-component prefix |
| 25 | ok (3) | ok / - | ok / - | 48 s / 80 s | p1 633: right (p2 not submitted, free star) | tape as two bit stacks (near integer + list of 30-bit chunks), integer-only inner reduce over 12M steps |

## New Relate findings

### A group variable imported into a CALL subquery cannot be used in a quantified-path predicate
- category: bug (Neo4j accepts the query)
- days: 2017 day 24
- repro:
  ```
  CREATE (:N {i: 0})-[:R]->(:N {i: 1})-[:R]->(:N {i: 2})-[:R]->(:N {i: 3});
  CYPHER 25 MATCH (:N {i: 0})-[pre:R]-{1}(x)
  CALL (pre, x) { MATCH (x)-[cs:R WHERE NOT cs IN pre]-{1,3}() RETURN count(*) AS c } RETURN c;
  ```
- observed (native and WASM): `syntax error: NonLocalGroupVariableReference: quantified predicates cannot reference
  another group variable`. Inside the CALL, `pre` is an imported value (a plain list of relationships), not a group
  variable of the inner pattern, so the rule should not apply.
- expected: `c = 2`. Neo4j 2025 (CYPHER 25) plans the same query without error (checked with EXPLAIN).
- workaround: re-bind it as a plain list before the CALL: `WITH [r IN pre | r] AS used, x CALL (used, x) { ... }`.

## Notes (no finding)
- `inf` and `nan` (any case) are float literals, so `LET inf = ...` / `[inf IN ...]` silently gives Infinity, or
  `predicate requires a boolean` in `CASE WHEN inf`. Neo4j does the same (`WITH 5 AS inf RETURN inf` returns
  Infinity), so this is not a Relate difference, but the error message does not hint at it.
- `coll.max([1, null, 3])` is null on both Relate and Neo4j (null sorts highest); day 24 coalesces.
- Day 24: a single `MATCH (:Port {n: 0})-[cs]-{1,60}()` over the 838k bridges was killed at 1.5 GB (var-length
  matches held in memory, known). Enumerating 5-component prefixes and running the rest in one CALL per prefix
  peaks at ~490 MB native / ~450 MB WASM (with 3-component prefixes: ~840 MB / 760 MB, so memory is not fully given
  back between CALL rows either).
- Day 22 part 2 (10,000,000 bursts on a 2D grid) fits in one statement: the grid is a list of 600 rows of 20
  integers (2 bits per cell), and bursts run in a 32 x 60 window of 64 integers that is written back (32 rows
  rebuilt) when the carrier leaves it. The inner step updates the window by slicing (`w[0..i] + [x] + w[i+1..]`),
  which was 2.5x faster than a 64-element `CASE` comprehension, and keeps its state in a list rather than a map
  (another ~20%): ~12 us per burst, 132 s native / 171 s WASM.
- Day 25 (12M Turing machine steps) also fits in one statement: the tape is two bit stacks, each an integer of up
  to 60 near cells plus a list of 30-bit chunks; the inner reduce works on integers only, so no list is copied per
  step: 48 s native / 80 s WASM, ~60-90 MB.
- Known limits designed around: AND not short-circuiting (day 20 `e[2] % e[1]` guarded inside CASE), no bitwise
  operators (days 22 and 25 pack cells with `/` and `%` by powers of 2 and 4).
