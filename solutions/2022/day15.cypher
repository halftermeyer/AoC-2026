// Advent of Code 2022 - Day 15: Beacon Exclusion Zone
// https://adventofcode.com/2022/day/15
// Rewrite (2025 style): the original creates Sensor nodes, then enumerates the ~97M points just outside each
// sensor's range (apoc.periodic.iterate, parallel) to find the uncovered one: far over Relate's budgets.
// Part 1: each sensor covers an interval of row $rowToCheck; sort, merge, subtract the beacons on that row.
// Part 2: the lost beacon sits just outside at least two sensor diamonds, on lines y - x = a and y + x = b at
// distance r + 1 of a sensor. Intersect every such a with every such b, keep the in-bounds points that no
// sensor covers (a few thousand candidates x the sensors).
// @params {rowToCheck: 2000000, max_coord: 4000000}
// @example-params {rowToCheck: 10, max_coord: 20}

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS l
WITH split(l, '=') AS p
WITH toInteger(split(p[1], ',')[0]) AS sx, toInteger(split(p[2], ':')[0]) AS sy,
     toInteger(split(p[3], ',')[0]) AS bx, toInteger(p[4]) AS by
WITH collect({sx: sx, sy: sy, bx: bx, by: by, r: abs(sx - bx) + abs(sy - by)}) AS sensors
CALL (sensors) {
  UNWIND sensors AS s
  WITH s, s.r - abs(s.sy - $rowToCheck) AS w
  WHERE w >= 0
  WITH s.sx - w AS lo, s.sx + w AS hi
  ORDER BY lo
  WITH collect([lo, hi]) AS ivs
  RETURN reduce(m = {end: -9223372036854775807, total: 0}, iv IN ivs |
    CASE WHEN iv[1] <= m.end THEN m
         WHEN iv[0] > m.end THEN {end: iv[1], total: m.total + iv[1] - iv[0] + 1}
         ELSE {end: iv[1], total: m.total + iv[1] - m.end} END).total
    - size(coll.distinct([s IN sensors WHERE s.by = $rowToCheck | s.bx])) AS part1
}
LET as = coll.distinct(coll.flatten([s IN sensors | [s.sy - s.sx + s.r + 1, s.sy - s.sx - s.r - 1]]))
LET bs = coll.distinct(coll.flatten([s IN sensors | [s.sy + s.sx + s.r + 1, s.sy + s.sx - s.r - 1]]))
UNWIND as AS a
UNWIND bs AS b
WITH part1, sensors, a, b WHERE (b - a) % 2 = 0
WITH part1, sensors, (b - a) / 2 AS x, (a + b) / 2 AS y
WHERE 0 <= x <= $max_coord AND 0 <= y <= $max_coord
  AND all(s IN sensors WHERE abs(s.sx - x) + abs(s.sy - y) > s.r)
RETURN part1, x * 4000000 + y AS part2
LIMIT 1;
