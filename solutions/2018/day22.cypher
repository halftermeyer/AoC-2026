// Advent of Code 2018 - Day 22: Mode Maze  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2018/day/22
// Port: depth and target were hard-coded (the real input) -> parsed from $data. Part 2 not in the original.
// Part 2 (new): Dial's algorithm over (x, y, tool) :State nodes in the fixed-point loop (no CHEAPEST / GDS
// Dijkstra in Relate): round d relaxes the states at distance d (index seek on dist). The grid is the target
// rectangle plus a margin of 50 (a Python Dijkstra gives the same answer from a margin of 30 up).
// AoC 2018 Day 22 Part 1 — Mode Maze: sum of risk levels
// Flat array erosion grid via reduce()

CYPHER 25
LET depth = toInteger(split(split($data, '\n')[0], ': ')[1])
LET tx = toInteger(split(split(split($data, '\n')[1], ': ')[1], ',')[0])
LET ty = toInteger(split(split(split($data, '\n')[1], ': ')[1], ',')[1])
LET w = tx + 1
LET total = (ty + 1) * w

LET flat_erosion = reduce(
  arr = [],
  pos IN range(0, total - 1) |
  head([x IN [pos % w] | head([y IN [pos / w] |
    head([geo IN [
      CASE
        WHEN x = 0 AND y = 0 THEN 0
        WHEN x = tx AND y = ty THEN 0
        WHEN y = 0 THEN toInteger(x) * 16807
        WHEN x = 0 THEN toInteger(y) * 48271
        ELSE toInteger(arr[pos - 1]) * toInteger(arr[pos - w])
      END
    ] | arr + [(toInteger(geo) + depth) % 20183]])
  ])])
)

LET risk = reduce(s = 0, pos IN range(0, total - 1) | s + flat_erosion[pos] % 3)
RETURN risk AS part1;

CREATE INDEX state22_id IF NOT EXISTS FOR (s:State) ON (s.id);

CREATE INDEX state22_dist IF NOT EXISTS FOR (s:State) ON (s.dist);

// Part 2: region type r forbids tool r (0 neither, 1 torch, 2 climbing gear). State id = (y * X + x) * 3 + tool,
// moves packed as target id * 10 + minutes (1 = step, 7 = switch to the other allowed tool)
CYPHER 25
LET depth = toInteger(split(split($data, '\n')[0], ': ')[1])
LET tx = toInteger(split(split(split($data, '\n')[1], ': ')[1], ',')[0])
LET ty = toInteger(split(split(split($data, '\n')[1], ': ')[1], ',')[1])
LET X = tx + 50
LET Y = ty + 50
LET ero = reduce(rows = [], y IN range(0, Y - 1) |
  rows + [reduce(row = [], x IN range(0, X - 1) |
    row + [(CASE
      WHEN x = 0 AND y = 0 THEN 0
      WHEN x = tx AND y = ty THEN 0
      WHEN y = 0 THEN x * 16807
      WHEN x = 0 THEN y * 48271
      ELSE row[x - 1] * rows[y - 1][x]
    END + depth) % 20183])])
LET kind = [row IN ero | [e IN row | e % 3]]
UNWIND range(0, X * Y - 1) AS cell
WITH X, Y, tx, ty, kind, cell % X AS x, cell / X AS y
UNWIND [t IN [0, 1, 2] WHERE t <> kind[y][x]] AS t
CREATE (st:State {id: (y * X + x) * 3 + t,
  nb: [((y * X + x) * 3 + 3 - t - kind[y][x]) * 10 + 7] +
      [d IN [[1, 0], [-1, 0], [0, 1], [0, -1]] WHERE 0 <= x + d[0] < X AND 0 <= y + d[1] < Y
         AND kind[y + d[1]][x + d[0]] <> t | (((y + d[1]) * X + x + d[0]) * 3 + t) * 10 + 1]})
SET st.dist = CASE WHEN x = 0 AND y = 0 AND t = 1 THEN 0 END
FOREACH (e IN CASE WHEN x = tx AND y = ty AND t = 1 THEN [1] ELSE [] END | SET st:End)
RETURN count(*) AS states;

CYPHER 25
UNWIND range(0, 100_000) AS d
CALL (d) {
  MATCH (e:End)
  WITH d, CASE WHEN e.dist IS NOT NULL AND e.dist < d THEN 1 / 0 ELSE 0 END AS go
  MATCH (a:State {dist: d})
  UNWIND a.nb AS nb
  WITH d + nb % 10 AS nd, nb / 10 AS tid
  MATCH (b:State {id: tid})
  WITH b, min(nd) AS nd
  WHERE b.dist IS NULL OR nd < b.dist
  SET b.dist = nd
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

MATCH (e:End)
RETURN e.dist AS part2;
