# New solutions (agent a): 2015 d6, d8, d13, d16, d18, d19, d21; 2018 d16; 2019 d1, d2

All 10 days pass the accepted answers on native and WASM; all are in solutions/<year>/ (2019 is a new folder).
Runs were one at a time through watch.sh (1500 MB, 300 s).

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | approach (one line) |
|---|---|---|---|---|---|
| 2015 d6 | ok (2 examples) | ok / ok | ok / ok | 2.3 s / 4.0 s | coordinate compression: y strips (one row each) x x segments, each segment replays its covering instructions with one integer state (2*brightness + on) |
| 2015 d8 | ok | ok / ok | ok / ok | 0.0 s / 0.0 s | replace escaped `\\` by a placeholder, then count `\"` and `\x` by length differences |
| 2015 d13 | ok (p1; p2 has none) | ok / ok | ok / ok | 0.1 s / 0.2 s | 7! seatings via reduce + coll.flatten; part 2 = max(total - weakest edge) |
| 2015 d16 | ok (made-up, page has none) | ok / ok | ok / ok | 0.0 s / 0.1 s | one :Sue node per line, compounds as dynamic properties `SET s[k] = v`, tape as map literal |
| 2015 d18 | ok (4 / 5 steps) | ok / ok | ok / ok | 4.4 s / 7.2 s | flat padded 0/1 list, 8 fixed neighbour offsets, one comprehension per step |
| 2015 d19 | ok (2 examples) | ok / ok | ok / ok | 0.0 s / 0.1 s | p1 all single replacements + coll.distinct; p2 element-count formula (generalised for e => single element) |
| 2015 d21 | ok (page boss, hp 8; no given answer) | ok / ok | ok / ok | 0.0 s / 0.1 s | 660 loadouts by UNWIND, fight decided by turns-to-kill |
| 2018 d16 | ok (p1; no program in example) | ok / ok | ok / ok | 0.1 s / 0.3 s | 16 ops in one CASE, AND/OR bit by bit; opcode resolution by elimination in a 16-round reduce |
| 2019 d1 | ok | ok / ok | ok / ok | 0.0 s / 0.0 s | reduce; part 2 a 30-step bounded reduce per mass |
| 2019 d2 | ok (p1, noun/verb 9/10; no p2) | ok / ok | ok / ok | 14.5 s / 25.1 s | Intcode in a reduce over size/4 steps with {mem, ip, halted}; p2 brute force over 10,000 (noun, verb) |

No day went to not-in-app.

### AND / OR do not short-circuit on row values (already in findings/rewrites.md; hit again)
- category: wrong result (error instead of a value) vs Neo4j
- days: 2015 d18 (first version)
- repro:
```cypher
RETURN [i IN [0, 1] | CASE WHEN i > 0 AND substring('abc', i - 1, 1) = 'a' THEN 1 ELSE 0 END] AS r;
// DataError: NumberOutOfRange: substring() start      (Neo4j 5, checked: [0, 1])
RETURN [i IN [1, 0] WHERE i = 0 OR 10 / i > 0] AS r;
// DataError: / by zero                                (Neo4j short-circuits OR too)
RETURN false AND substring('abc', -1, 1) = 'a' AS r;   // false: a constant left side does short-circuit
```
- Also in a WITH ... WHERE over UNWIND rows. Same item as rewrites.md, recorded here only as one more day hitting it
  (a bounds guard `inside AND substring(...)` while parsing a grid).
- workaround used: nested `CASE WHEN NOT guard THEN 0 WHEN substring(...) = '#' THEN 1 ELSE 0 END`.

### Note: worked as in Neo4j (no finding)
- Dynamic property writes `SET s[key] = value` (2015 d16), chained comparisons `a <= x < b` (2015 d6),
  `coll.flatten`, `coll.distinct`, `coll.sort`, `coll.min` (d13, d19, d21), `LET` after `UNWIND` (d6, d2).
- 2019 d2 p2 (10,000 Intcode runs of up to 30 steps on a 117-integer memory in a map state) takes 14.5 s native,
  25 s WASM: the cost of copying the state map + list each step, i.e. the known deep-copy item 3.1; not re-reported.
