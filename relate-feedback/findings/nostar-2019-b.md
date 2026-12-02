# New 2019 solutions without accepted answers (agent nostar-2019-b): days 12, 14, 16, 18, 20, 22, 24

All runs through `watch.sh 1500 300`, one at a time. Times are the whole file on the real input (native from
aoc.py, WASM from tools/wasm_run.mjs). Answers were submitted with tools/submit.py only after the example(s) passed
on both engines, the real input gave the same value on both, and a throwaway Python script agreed.

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions (answer: result) | approach (one line) |
|---|---|---|---|---|---|---|
| 12 | ok (179 / 2772; ex 2: 1940 / 4686774924) | ok / ok | ok / ok | 6.1 s / 9.9 s | p1 9958: right; p2 318382803780324: right | axes are independent: per-axis state list stepped in a reduce; p2 = per-axis period (outer x inner reduce, done state carried) and LCM |
| 14 | ok (13312 / 82892753; ex 2: 2210736 / 460664) | ok / ok | ok / ok | 0.08 s / 0.17 s | p1 870051: right; p2 1863741: right | chemicals in topological order (longest distance from FUEL), ore(f) = one reduce with ceil(need / batch); p2 doubling + bisection in one reduce |
| 16 | ok (24176176; ex 2: p2 84462026) | ok / ok | ok / ok | 1.5 s / 2.2 s | p1 58100105: right; p2 41781287: right | p1 100 phases from prefix sums (built from 26-blocks to stay linear); p2 closed form: digit k = sum C(j+99, 99) x[k+j] mod 10, coefficients by Lucas mod 2 and mod 5 + CRT |
| 18 | ok (136; ex 2: p2 72; also 8, 86, 132, 81, p2 8 checked) | ok / ok | ok / ok | 2.0 s / 3.3 s | p1 4406: right; p2 1964: right | BFS per key / start carrying the needed keys (doors + keys passed over); DP by layers (one key per move), states packed in one integer, sorted and deduplicated per layer |
| 20 | ok (58 / none; ex 2: 77 / 396) | ok / ok | ok / ok | 3.8 s / 8 s | p1 458: right; p2 5502: right | portal tiles as (:P) with BFS walking distances as [:W]; Bellman-Ford-like fixed-point rounds (CALL IN TRANSACTIONS); p2 on the graph copied on levels 0..3n with a cap check |
| 22 | ok (7; p2 on a 10007-card deck x 7, checked by brute force) | ok / ok | ok / ok | 0.00 s / 0.01 s | p1 6326: right; p2 40522432670594: right | shuffle = linear map a p + b mod m; p2 a^N by square-and-multiply, inverses by Fermat, x * y mod m by 16-bit chunks of y (no 128-bit, no bitwise) |
| 24 | ok (2129920 / 99) | ok / ok | ok / ok | 2.6 s / 4.2 s | p1 18842609: right; p2 2059: right | p1 25-bit grid in a reduce with the seen ratings; p2 all levels in one flat list, per-cell precomputed neighbour offsets (same level, outer, inner edge) |

## Notes

- None of these days needed the graph to be large: day 18's layered DP keeps at most ~400 states per layer once
  "keys passed over" are part of a path's requirements, so a list-based DP is enough (no CHEAPEST needed).
- Day 20 part 2 reaches level ~120 on the real input; levels are capped at 3 x the number of portal tiles and the
  query returns null if any node of the deepest level was reached in fewer steps than the answer.
- Day 22 relies on `%` keeping the sign of the dividend (as in Neo4j): every residue is normalised with
  `(v % m + m) % m`.

## New Relate findings

None that are not already in FEEDBACK-2015-2023.md. The only friction was `string.repeat()` being an unknown
function (padding lines of the day 20 map); padding with `[x IN range(1, k) | ' ']` works. Not a Relate
issue: Neo4j 5 / Cypher 25 also answers "Unknown function 'string.repeat'" (checked read-only).
