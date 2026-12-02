// Advent of Code 2019 - Day 24: Planet of Discord
// https://adventofcode.com/2019/day/24
// @example-params {minutes: 10}
// @params {minutes: 200}
// Part 1: the 5x5 grid is a list of 25 bits, stepped in a reduce that keeps the biodiversity ratings seen so far
// and stops on the first repeat. Part 2: the recursive levels are one flat list of 25-cell levels (level + 1 =
// inner grid), wide enough for the spread (at most one level per two minutes, plus padding). Each cell has a
// precomputed list of flat offsets to its neighbours: same level, the outer level's cell next to the centre
// (-25 + cell - i), or the five edge cells of the inner level (+25 + cell - i). The padding levels and the
// centre cells stay empty.

CYPHER 25
LET g0 = [c IN split(string.join([l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)], ''), '') |
  CASE c WHEN '#' THEN 1 ELSE 0 END]
LET dirs = [[-1, 0], [1, 0], [0, -1], [0, 1]]
LET nb1 = [i IN range(0, 24) | [d IN dirs WHERE 0 <= i / 5 + d[0] < 5 AND 0 <= i % 5 + d[1] < 5 |
  (i / 5 + d[0]) * 5 + i % 5 + d[1]]]
LET p1 = reduce(s = {g: g0, seen: [], ans: null}, _ IN range(1, 100000) | CASE WHEN s.ans IS NOT NULL THEN s ELSE
  head([bd IN [reduce(b = 0, i IN range(0, 24) | b + s.g[i] * toInteger(2 ^ i))] |
    CASE WHEN bd IN s.seen THEN {g: s.g, seen: s.seen, ans: bd} ELSE
    {g: [i IN range(0, 24) | head([k IN [reduce(a = 0, j IN nb1[i] | a + s.g[j])] |
          CASE WHEN k = 1 OR (s.g[i] = 0 AND k = 2) THEN 1 ELSE 0 END])],
     seen: s.seen + bd, ans: null} END]) END)
LET part1 = p1.ans
LET edge = {d10: [0, 1, 2, 3, 4], dm10: [20, 21, 22, 23, 24], d01: [0, 5, 10, 15, 20], d0m1: [4, 9, 14, 19, 24]}
LET deltas = [i IN range(0, 24) | coll.flatten([d IN dirs |
  head([rc IN [[i / 5 + d[0], i % 5 + d[1]]] |
    CASE WHEN rc[0] < 0 OR rc[0] > 4 OR rc[1] < 0 OR rc[1] > 4 THEN [-25 + (2 + d[0]) * 5 + 2 + d[1] - i]
         WHEN rc[0] = 2 AND rc[1] = 2 THEN
           [c IN CASE d WHEN [1, 0] THEN edge.d10 WHEN [-1, 0] THEN edge.dm10 WHEN [0, 1] THEN edge.d01 ELSE edge.d0m1 END |
            25 + c - i]
         ELSE [rc[0] * 5 + rc[1] - i] END])], 1)]
LET nl = $minutes + 5
LET mid = nl / 2
LET G0 = [x IN range(0, nl * 25 - 1) | CASE WHEN x / 25 = mid THEN g0[x % 25] ELSE 0 END]
LET G = reduce(g = G0, _ IN range(1, $minutes) |
  [x IN range(0, nl * 25 - 1) | CASE WHEN x % 25 = 12 OR x < 25 OR x >= (nl - 1) * 25 THEN 0 ELSE
    head([k IN [reduce(a = 0, d IN deltas[x % 25] | a + g[x + d])] |
      CASE WHEN k = 1 OR (g[x] = 0 AND k = 2) THEN 1 ELSE 0 END]) END])
LET part2 = CASE WHEN G[0..50] + G[(nl - 2) * 25..] = [x IN range(1, 100) | 0] THEN reduce(a = 0, v IN G | a + v) END
RETURN part1, part2;
