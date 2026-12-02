# Missing part 2s added to existing solutions (Relate 1.5.0)

All runs through `watch.sh 1500 300`, one at a time. Part 1 statements are unchanged (same values). Each part 2 is a
new statement appended to the existing `dayNN.cypher`. Times: the part 2 statement only, native / WASM.
Answers were cross-checked against a Python solution (written for the check, not kept) before submitting.

| day | example p2 | native p1/p2 | wasm p1/p2 | p2 time native / wasm | submissions | approach (one line) |
|---|---|---|---|---|---|---|
| 2017 d5 | ok (10) | ok / ok | ok / ok | 27 s / 40 s | 1 (right) | offsets that reach 2 or 3 stay in {2,3} and settle from the front: the settled prefix becomes 10-bit chunks crossed with a precomputed (state, entry) -> (state, exit, jumps) table; the tail is simulated jump by jump |
| 2018 d22 | ok (45) | ok / ok | ok / ok | 3.4 s / 5.8 s | 1 (right) | Dial's algorithm over (x, y, tool) :State nodes in the fixed-point loop (index seek on dist), grid = target + 50 |
| 2018 d23 | ok (36, example 2) | ok / ok | ok / ok | 2.0 s / 3.5 s | 1 (right) | best-first box search in one reduce: key = bots touching the box, then distance to origin, then size; split in 8 until a 1x1x1 box pops (111 pops) |
| 2021 d16 | ok (1, example 2; and the 7 other p2 examples) | ok / ok | ok / ok | 0.02 s / 0.03 s | 1 (right) | the original automaton's :Queue tokens in bit order, evaluated by a stack machine in one reduce |
| 2021 d18 | ok (3993) | ok / ok | ok / ok | 2.2 s / 3.2 s | 1 (right) | leaves as a flat list (value*8 + depth): one pass explodes all depth-5 pairs, a stack walk splits (and explodes at once), magnitude by stack; 9,900 ordered pairs as rows |
| 2021 d21 | ok (444356092776315) | ok / ok | ok / ok | 4.5 s / 7.0 s | 1 (right) | dense list of universe counts per (mover pos, score, other pos, score), each turn pulled from the 7 roll sums |
| 2021 d22 | ok (2758514936282235, example 2) | ok / ok | ok / ok | 10.3 s / 16.8 s | 1 (right) | signed cuboid intersections in one reduce (40.7k signed cuboids) |
| 2022 d17 | ok (1514285714288) | ok / ok | ok / ok | 1.0 s / 1.4 s | - (already accepted) | 5,000 rocks in one reduce (rows as 7-bit integers tested with / and %), smallest period whose last 1,000 height deltas repeat, extrapolate |
| 2022 d20 | ok (1623178306) | ok / ok | ok / ok | 6.4 s / 7.3 s | - (already accepted) | order as a list of ids: coll.indexOf, cut, insert at (i + v) mod (n - 1), 50,000 moves |
| 2023 d21 | ok (167004 at 500 steps) | ok / ok | ok / ok | 1.1 s / 2.0 s | - (already accepted) | BFS frontiers on the infinite tiling (bipartite: next = neighbours minus previous, dedup/difference with one coll.sort of tagged keys), quadratic in tiles from steps 65, 196, 327 |

Whole-file times are dominated by the unchanged graph part 1s: 2021 d18 ~89 s native / ~194 s WASM, 2021 d22
~92 s / ~175 s, 2022 d17 ~83 s / ~186 s, 2022 d20 ~107 s / ~192 s. Peak RSS stayed under 475 MB everywhere.

New example files: `solutions/2018/examples/day23-2.txt`, `solutions/2021/examples/day16-2.txt`,
`solutions/2021/examples/day22-2.txt`. New params: 2017 d5 `{k: 10}` (example `{k: 2}`, chunk width), 2023 d21
`steps2` (26501365; example 500, solved by plain BFS since the example grid does not tile quadratically).

## New Relate findings

None. Nothing failed for a Relate-specific reason; every limit hit was already known:
- 2017 d5 part 2 (25M jumps) is out of reach one reduce step per jump: part 1 costs ~28 us per jump (each step
  rebuilds the 1,043-element list: known item 3.1), so ~700 s; hence the chunk-table rewrite (27 s).
- 2021 d18 / d21 / d22, 2022 d17 / d20: the graph loops of part 1 (one transaction per action) are far too slow
  for part 2's volume (9,900 additions, 10^12 rocks, 50,000 moves), so part 2 uses lists in a reduce.

## Notes (no finding)
- `reduce(a = 0, c IN cells WHERE cond | ...)` is a parse error ("expected Pipe, got WHERE"): Neo4j's reduce has
  no WHERE either, so this is Cypher, not Relate. Use `reduce(a = 0, c IN [c IN cells WHERE cond] | ...)`.
- Worked as in Neo4j and fast: `coll.indexOf` on a 5,000-int list (20k calls in 0.09 s), `coll.sort` and
  `coll.distinct` on lists of a few thousand ints, list slice equality `d[a..b] = d[c..e]` over 1,000 elements,
  `reduce(r = null, x IN [v] | ...)` lets nested 5-6 deep, nested-block reduce (outer blocks skip when done),
  Dial's algorithm in the fixed-point loop (~1,000 rounds in 1.9 s native).
