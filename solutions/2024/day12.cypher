// Advent of Code 2024 - Day 12: Garden Groups
// https://adventofcode.com/2024/day/12
// $data = puzzle input. Statements end with ';' at end of line.
// Graph: one (:Cell {id, lab, p, k}) per plot and a [:SAME] edge between orthogonal neighbours with the same plant.
// Regions are the connected components: label propagation (each cell takes the smallest id around it) in the
// fixed-point loop, only from the cells that changed in the previous round (:Front). Read from the padded grid at
// creation: p = fence sides of the cell (4 - same neighbours) and k = corners of the cell (one per diagonal
// quadrant that is convex, both sides different, or concave, both sides same and the diagonal different).
// A region has as many sides as corners: part 1 = sum area * sum p, part 2 = sum area * sum k.

CREATE INDEX cell_id IF NOT EXISTS FOR (c:Cell) ON (c.id);

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET W = size(rows[0])
LET pad = [i IN range(1, W + 2) | '.']
LET g = [pad] + [r IN rows | ['.'] + split(r, '') + ['.']] + [pad]
UNWIND range(1, size(rows)) AS y
UNWIND range(1, W) AS x
WITH g, y, x, g[y][x] AS ch
WITH y, x, ch, [d IN [[-1, 0], [0, 1], [1, 0], [0, -1]] | g[y + d[0]][x + d[1]] = ch] AS nb,
     [d IN [[-1, -1], [-1, 1], [1, 1], [1, -1]] |
       [g[y + d[0]][x] = ch, g[y][x + d[1]] = ch, g[y + d[0]][x + d[1]] = ch]] AS q
CREATE (c:Cell:Front {id: y * 1000 + x, lab: y * 1000 + x,
  p: size([b IN nb WHERE NOT b]),
  k: size([t IN q WHERE (NOT t[0] AND NOT t[1]) OR (t[0] AND t[1] AND NOT t[2])])})
RETURN count(*) AS cells;

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), '')]
UNWIND range(0, size(rows) - 1) AS y
UNWIND range(0, size(rows[0]) - 1) AS x
UNWIND [[0, 1], [1, 0]] AS d
WITH rows, y, x, d WHERE y + d[0] < size(rows) AND x + d[1] < size(rows[0])
WITH y, x, d WHERE rows[y][x] = rows[y + d[0]][x + d[1]]
MATCH (a:Cell {id: (y + 1) * 1000 + x + 1}), (b:Cell {id: (y + 1 + d[0]) * 1000 + x + 1 + d[1]})
CREATE (a)-[:SAME]->(b)
RETURN count(*) AS edges;

// label propagation from the cells changed in the last round, until none changed (at most one round per
// cell; bound 100_000 instead of 1_000_000: the rows left after BREAK cost ~220 MB on native)
CYPHER 25
UNWIND range(1, 100_000) AS i
CALL (i) {
  WITH i, CASE WHEN COUNT { (:Front) } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (a:Front)
  REMOVE a:Front
  WITH a
  MATCH (a)-[:SAME]-(b:Cell)
  WHERE a.lab < b.lab
  WITH b, min(a.lab) AS m
  WHERE m < b.lab
  SET b.lab = m, b:Front
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 1 and part 2
CYPHER 25
MATCH (c:Cell)
WITH c.lab AS region, count(*) AS area, sum(c.p) AS perimeter, sum(c.k) AS sides
RETURN sum(area * perimeter) AS part1, sum(area * sides) AS part2;
