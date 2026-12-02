// Advent of Code 2023 - Day 18: Lavaduct Lagoon  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/18
// Port: the Python cells computing $nodes (dig corners) and $edges -> reduce over the parsed lines.
// apoc.nodes.link -> UNWIND range + CREATE. gds.wcc.write on 'regions' -> flood fill from the corner the final
// query uses as the exterior (min x, min y), over UP|RIGHT in both directions, among non-Trench points; the
// flooded points get region 0, the others keep no region, and the final query counts the Cubes that are Trench
// or not in the exterior's region (`c.region` -> `coalesce(c.region, 1)`; setting region 1 on every point first
// passed 1.5 GB on the real input).
// Original bug fixed: the projection filters targets on `Point&!Border`, but this notebook never sets :Border
// (copied from day 10); with it, WCC joins inside and outside through the trench. Read as `&!Trench`.
// Part 2 is pure Python in the notebook (shoelace formula + half the perimeter + 1): written here in Cypher with
// the same formula, no graph. The notebook ran part 1 on the example only.

CREATE INDEX point_x_y IF NOT EXISTS
FOR (c:Point) ON (c.x, c.y);

CYPHER 25
LET dir_vects = {R: {x: 1, y: 0}, L: {x: -1, y: 0}, U: {x: 0, y: 1}, D: {x: 0, y: -1}}
LET vects = [l IN split($data, '\n') | {x: dir_vects[split(l, ' ')[0]].x * toInteger(split(l, ' ')[1]),
                                         y: dir_vects[split(l, ' ')[0]].y * toInteger(split(l, ' ')[1])}]
LET nodes = reduce(ns = [{x: 0, y: 0}], v IN vects | ns + [{x: ns[-1].x + v.x, y: ns[-1].y + v.y}])
UNWIND nodes AS n
MERGE (c:Cube:Point {x:n.x, y:n.y});

CYPHER 25
LET dir_vects = {R: {x: 1, y: 0}, L: {x: -1, y: 0}, U: {x: 0, y: 1}, D: {x: 0, y: -1}}
LET lines = split($data, '\n')
LET vects = [l IN lines | {x: dir_vects[split(l, ' ')[0]].x * toInteger(split(l, ' ')[1]),
                           y: dir_vects[split(l, ' ')[0]].y * toInteger(split(l, ' ')[1])}]
LET nodes = reduce(ns = [{x: 0, y: 0}], v IN vects | ns + [{x: ns[-1].x + v.x, y: ns[-1].y + v.y}])
LET edges = [i IN range(0, size(vects) - 1) | [nodes[i], nodes[i + 1], substring(split(lines[i], ' ')[2], 1, 7)]]
UNWIND edges AS e
MATCH (c1:Cube:Point {x:e[0].x, y:e[0].y})
MATCH (c2:Cube:Point {x:e[1].x, y:e[1].y})
CREATE (c1)-[:DIG_TO {color:e[2]}]->(c2);

MATCH (c:Cube)
WITH min(c.x) AS minx, max(c.x) AS maxx, min(c.y) AS miny, max(c.y) AS maxy
UNWIND [x IN range(2*minx - 1, 2*maxx + 1)| 0.5 * x] AS x
UNWIND [y IN range(2*miny - 1, 2*maxy + 1)| 0.5 * y] AS y
CALL {
WITH x, y
MERGE (:Point {x:x, y:y})
} IN TRANSACTIONS OF 10000 ROWS;

MATCH (p:Point)
WHERE p.x%1 = 0 AND p.y%1 = 0
SET p:Cube;

MATCH (p:Point)
WITH p, p.x AS x, p.y AS y
ORDER BY x, y
WITH collect(p) AS col, x
CALL (col) {
  UNWIND range(0, size(col) - 2) AS i
  WITH col[i] AS a, col[i + 1] AS b
  CREATE (a)-[:UP]->(b)
} IN TRANSACTIONS OF 10 ROWS;

MATCH (p:Point)
WITH p, p.x AS x, p.y AS y
ORDER BY y, x
WITH collect(p) AS col, y
CALL (col) {
  UNWIND range(0, size(col) - 2) AS i
  WITH col[i] AS a, col[i + 1] AS b
  CREATE (a)-[:RIGHT]->(b)
} IN TRANSACTIONS OF 10 ROWS;

MATCH (a)-[e:DIG_TO]->(b)
MATCH p=shortestPath((a)-[:UP|RIGHT*]-(b))
UNWIND nodes(p) AS t
SET t:Trench;

// gds.wcc.write(regions) -> flood fill region 0 from the exterior corner
MATCH (p:Point)
WITH min(p.x) AS minx, min(p.y) AS miny
MATCH (ext:Point {x:minx, y:miny})
SET ext.region = 0, ext:Frontier;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (a:Frontier)
  REMOVE a:Frontier
  WITH a
  MATCH (a)-[:UP|RIGHT]-(b:Point&!Trench)
  WHERE b.region IS NULL
  SET b.region = 0, b:Frontier
  WITH count(DISTINCT b) AS n
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS flood_rounds;

MATCH (p:Point)
WITH min(p.x) AS minx, min(p.y) AS miny
MATCH (ext:Point {x:minx, y:miny})
WITH ext.region AS ext_region
MATCH (c:Cube)
WHERE c:Trench OR coalesce(c.region, 1) <> ext_region
RETURN count(c) AS part1;

// part 2 (Python in the notebook): the real instructions are hidden in the colors
CYPHER 25
LET dir_vects = {`0`: {x: 1, y: 0}, `2`: {x: -1, y: 0}, `3`: {x: 0, y: 1}, `1`: {x: 0, y: -1}}
LET vects = [l IN split($data, '\n') |
  {l: reduce(acc = 0, c IN split(substring(split(l, ' ')[2], 2, 5), '') | acc * 16 + size(split('0123456789abcdef', c)[0])),
   d: dir_vects[substring(split(l, ' ')[2], 7, 1)]}]
LET corners = reduce(ns = [{x: 0, y: 0}], v IN vects | ns + [{x: ns[-1].x + v.d.x * v.l, y: ns[-1].y + v.d.y * v.l}])
LET n = size(corners)
LET area = abs(reduce(a = 0, i IN range(0, n - 1) |
                 a + corners[i].x * corners[(i + 1) % n].y - corners[(i + 1) % n].x * corners[i].y)) / 2.0
RETURN toInteger(area + 0.5 * reduce(s = 0, v IN vects | s + v.l) + 1) AS part2;
