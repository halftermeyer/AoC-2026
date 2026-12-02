# 2019 days 3-11 (new solutions, answers submitted from Relate)

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions | approach (one line) |
|-----|---------|--------------|------------|--------------------|-------------|---------------------|
| 3  | ok (6/30, 159/610) | ok / ok | ok / ok | 0.16 / 0.27 s | p2: 1 right (p1 was already accepted) | segments per wire (reduce), H x V segment pairs, steps before segment + offset |
| 4  | ok (synthetic range 111111-111122: 10/1) | ok / ok | ok / ok | 0.06 / 0.12 s | p1 1 right, p2 1 right | six nested UNWINDs generate only non-decreasing digit strings (5,005 rows), digit counts |
| 5  | ok (echo; 999/1000/1001 program) | ok / ok | ok / ok | 0.01 / 0.04 s | p1 1 right, p2 1 right | Intcode reduce (shared interpreter) |
| 6  | ok (42; 4) | ok / ok | ok / ok | ~1 / ~1 s (fixed-point loop) | p1 1 right, p2 1 right | (:Body)-[:ORBITS]->() tree, fixed-point loop gives each body its ancestor list; common prefix for part 2 |
| 7  | ok (43210; 139629729) | ok / ok | ok / ok | 1.1 / 1.5 s | p1 1 right, p2 1 right | 120 phase orders as rows; part 2 keeps five machines in a list and goes round them |
| 8  | ok (1; 2x2 image) | ok / ok | ok / ok | 0.02 / 0.04 s | p1 1 right, p2 1 right | layers by slicing, first non-2 pixel, letters read with the AoC font (as 2016 d8) |
| 9  | ok (quine) | ok / ok | ok / ok | 7.1 / 8.3 s | p1 1 right, p2 1 right | Intcode, 371k steps in an outer 1000 x inner 1000 reduce |
| 10 | ok (210 / 802 on the 20x20 map) | ok / ok | ok / ok | 1.4 / 1.8 s | p1 1 right, p2 1 right | all pairs, gcd-reduced directions; part 2 orders by (rank on the ray, clockwise atan2) |
| 11 | ok (6, synthetic program replaying the page's outputs) | ok / ok | ok / ok | 2.4 / 3.2 s | p1 1 right, p2 1 right | robot reduce over moves around an Intcode run-until-input; panels as two parallel lists + coll.indexOf |

No wrong submissions. Every answer was cross-checked with an independent Python script before submitting.
Nothing left in not-in-app.

## Notes (not Relate bugs)

- Intcode (days 5, 7, 9, 11) is one interpreter text, identical in the four files: state
  `{mem, ip, rb, inq, outq, st}`, one step = decode + addresses + two reads + at most one write by slicing
  (`mem[..a] + [v] + mem[a+1..]`, ~30 us for 2,000 cells, vs ~460 us for the `[i IN range(...) | CASE i WHEN a ...]`
  comprehension used by day 2), memory grown with zeros on a write past the end. Steps run as outer x inner
  `reduce` that skips once `st <> 0` (halted or waiting for input), so machines can be resumed (days 7 and 11).
- `least()` / `greatest()` do not exist (Neo4j has none either): bounds checks written as `(p - a) * (p - b) <= 0`.
- `collect()` drops nulls, so `collect(x)[1]` after `ORDER BY` is not "the second row's x" when the first row's x is
  null (standard Cypher; bit me in day 11). Used `max(CASE k WHEN ... END)` instead.

## NEW Relate issues

### Binding a value with `head([x IN [v] | body])` deep-copies the body's result at every level; `reduce(r = null, x IN [v] | body)` does not
- category: performance
- days: 2019 day 9 (and 5, 7, 11, same interpreter)
- repro:
```cypher
RETURN reduce(s = {mem: range(1, 2000), i: 0}, k IN range(1, 100000) | {mem: s.mem, i: s.i + 1}).i AS a;
// 0.82 s (baseline: one copy of the 2,000-element list per step, already item 3.1)
RETURN reduce(s = {mem: range(1, 2000), i: 0}, k IN range(1, 100000) | head([c IN [1] | {mem: s.mem, i: s.i + c}])).i AS a;
// 1.68 s
RETURN reduce(s = {mem: range(1, 2000), i: 0}, k IN range(1, 100000) |
  head([c IN [1] | head([d IN [1] | head([e IN [1] | {mem: s.mem, i: s.i + c + d + e}])])])).i AS a;
// 3.41 s: one more full copy of the map per nesting level
RETURN reduce(s = {mem: range(1, 2000), i: 0}, k IN range(1, 100000) |
  reduce(t = null, c IN [[1, 2]] | reduce(u = null, d IN [c[0] + c[1]] | {mem: s.mem, i: s.i + d}))).i AS a;
// 0.92 s: same "let" chain written with reduce, no extra copy
RETURN reduce(s = {mem: range(1, 2000), i: 0}, k IN range(1, 100000) | {mem: s.mem, i: head([c IN [1] | s.i + c])}).i AS a;
// 0.88 s: reading s.mem / s.i inside the comprehension is free; only the big RESULT is copied
```
- observed: `head([x IN [value] | ...])`, the usual Cypher idiom for a local "let" inside an expression, costs one
  deep copy of whatever the comprehension returns, per nesting level (the comprehension builds a list holding the
  result, then `head` copies it out). An interpreter step that binds 4 intermediate values that way copies the whole
  machine state 4 extra times: day 9 (371k Intcode steps, 1,076-cell memory) took 16.1 s native / 16.6 s WASM, and
  7.0 s / 8.2 s after replacing the four `head([...])` levels by `reduce(r = null, x IN [...] | ...)`.
- expected: moving the single element out of a one-element list should not copy it (share or move the value).
  Same root as item 3.1 (values are deep-copied), but this idiom is everywhere in pure-Cypher state machines and
  the cost is invisible; a `LET` inside expressions, or move semantics for `head` / `last` / `[0]` on a temporary
  list, would remove it.
- workaround used: `reduce(rN = null, x IN [value] | body)` as the let (written in the headers of days 5, 7, 9, 11).
