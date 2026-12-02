// Advent of Code 2016 - Day 22: Grid Computing
// https://adventofcode.com/2016/day/22
// Part 1: one [x, y, size, used, avail] list per df line; viable pairs counted by a comprehension per node.
// Part 2: the grid has one empty node, "walls" (nodes whose data never fits in the empty one) and nodes that
// all fit in it, so only the hole moves. BFS (frontier lists) moves the hole next to the goal data at
// (max x, 0) without crossing it; one step moves the goal one left; then each further step left costs
// 5 moves of the hole around the goal (needs the top two rows wall-free, checked: else part2 is null).

CYPHER 25
LET nodes = [l IN split($data, '\n') WHERE l STARTS WITH '/dev/grid/' |
  head([t IN [[w IN split(l, ' ') WHERE w <> '']] | head([xy IN [split(t[0], '-')] |
    [toInteger(substring(xy[1], 1)), toInteger(substring(xy[2], 1)),
     toInteger(replace(t[1], 'T', '')), toInteger(replace(t[2], 'T', '')), toInteger(replace(t[3], 'T', ''))]])])]
LET part1 = reduce(c = 0, a IN nodes |
  c + CASE WHEN a[3] = 0 THEN 0 ELSE size([b IN nodes WHERE b[4] >= a[3] AND (b[0] <> a[0] OR b[1] <> a[1])]) END)
LET w = coll.max([a IN nodes | a[0]]) + 1
LET h = coll.max([a IN nodes | a[1]]) + 1
LET hole = head([a IN nodes WHERE a[3] = 0])
LET open = reduce(g = [i IN range(0, w * h - 1) | false], a IN nodes |
  CASE WHEN a[3] <= hole[2] THEN [i IN range(0, w * h - 1) | CASE WHEN i = a[1] * w + a[0] THEN true ELSE g[i] END]
  ELSE g END)
LET goal = w - 1
LET target = w - 2
LET bfs = reduce(s = {prev: [], front: [hole[1] * w + hole[0]], d: 0, found: -1}, _ IN range(1, w * h) |
  CASE WHEN s.found >= 0 OR size(s.front) = 0 THEN s
  WHEN target IN s.front THEN {prev: [], front: [], d: s.d, found: s.d}
  ELSE {prev: s.front, d: s.d + 1, found: -1,
        front: coll.distinct(coll.flatten([c IN s.front |
          [nb IN [CASE WHEN c % w > 0 THEN c - 1 END, CASE WHEN c % w < w - 1 THEN c + 1 END, c - w, c + w]
           WHERE nb IS NOT NULL AND 0 <= nb < w * h AND nb <> goal AND NOT nb IN s.front AND NOT nb IN s.prev
                 AND open[nb]]]))}
  END)
LET topfree = all(i IN range(0, 2 * w - 1) WHERE open[i])
RETURN part1, CASE WHEN topfree AND bfs.found >= 0 THEN bfs.found + 1 + 5 * (w - 2) END AS part2;
