// Advent of Code 2018 - Day 6: Chronal Coordinates  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2018/day/6
// @example-params {limit: 32}
// Port: the 3 WITH steps carrying the per-cell list of 50 {ix, dist} maps through ~100k rows were killed at
// 1.5 GB in 2 s (each map value costs ~1.1 KB in Relate); with plain integers instead they hit the known
// 256 MB single-value limit of WITH -> the 3 WITH steps folded into one expression (head([x IN [..] | ..]) lets).
// Port: the 10000 distance limit made coalesce($limit, 10000) so the example can use 32.
// AoC 2018 Day 6 — Chronal Coordinates (both parts)
// Manhattan distance Voronoi + total distance region

CYPHER 25
LET coords = [line IN split($data, '\n') WHERE size(line) > 0 |
  {x: toInteger(split(line, ', ')[0]), y: toInteger(split(line, ', ')[1])}
]
LET min_x = reduce(m = 9999, c IN coords | CASE WHEN c.x < m THEN c.x ELSE m END)
LET max_x = reduce(m = 0, c IN coords | CASE WHEN c.x > m THEN c.x ELSE m END)
LET min_y = reduce(m = 9999, c IN coords | CASE WHEN c.y < m THEN c.y ELSE m END)
LET max_y = reduce(m = 0, c IN coords | CASE WHEN c.y > m THEN c.y ELSE m END)
RETURN coords, min_x, max_x, min_y, max_y

NEXT

UNWIND range(min_x, max_x) AS gx
UNWIND range(min_y, max_y) AS gy
WITH min_x, max_x, min_y, max_y, gx, gy,
  head([dists IN [[ix IN range(0, size(coords)-1) | {ix: ix, dist: abs(coords[ix].x - gx) + abs(coords[ix].y - gy)}]] |
    head([min_dist IN [reduce(m = 9999, d IN dists | CASE WHEN d.dist < m THEN d.dist ELSE m END)] |
      head([closest IN [[d IN dists WHERE d.dist = min_dist]] |
        [CASE WHEN size(closest) = 1 THEN closest[0].ix ELSE -1 END, reduce(s = 0, d IN dists | s + d.dist)]])])]) AS ot
WITH min_x, max_x, min_y, max_y, gx, gy, ot[0] AS owner, ot[1] AS total_dist
WITH min_x, max_x, min_y, max_y,
  collect(CASE WHEN owner >= 0 THEN {owner: owner, border: gx = min_x OR gx = max_x OR gy = min_y OR gy = max_y} END) AS cells,
  sum(CASE WHEN total_dist < coalesce($limit, 10000) THEN 1 ELSE 0 END) AS part2
WITH cells, part2,
  coll.distinct([c IN cells WHERE c IS NOT NULL AND c.border | c.owner]) AS infinite_owners
WITH part2,
  [c IN cells WHERE c IS NOT NULL AND NOT c.owner IN infinite_owners | c.owner] AS finite_cells
UNWIND finite_cells AS owner
WITH part2, owner, count(*) AS area
ORDER BY area DESC
LIMIT 1
RETURN area AS part1, part2;
