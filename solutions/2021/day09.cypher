// Advent of Code 2021 - Day 9: Smoke Basin  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/9

// (Neo4j 4 'CREATE BTREE INDEX' -> plain range index)
CREATE INDEX point_coords IF NOT EXISTS FOR (n:Point) ON (n.x, n.y, n.z);

MATCH (n) DETACH DELETE n;

// part 1

// create Points (LOAD CSV + linenumber() -> split($data) + index)
CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS ix
WITH [x IN split(lines[ix],'') | toInteger(x)] AS line, ix + 1 AS line_no
WITH line_no, line
FOREACH (col_no IN range(0, size(line)-1) |
    CREATE (:Point {x: col_no, y: line_no, z: line[col_no]})
)
RETURN count(line) AS _;

// create horizontal rels
MATCH (l:Point), (r:Point)
WHERE l.y = r.y AND l.x + 1 = r.x
CREATE (l)-[:NEXT_TO {dir: "horizontal"}]->(r);

// create vertical rels
MATCH (u:Point), (d:Point)
WHERE u.y + 1 = d.y AND u.x = d.x
CREATE (u)-[:NEXT_TO {dir: "vertical"}]->(d);

// get sum of risk_levels
MATCH (p:Point)-[:NEXT_TO]-(n:Point)
WITH p, collect(n) AS neighbors
WHERE none(n in neighbors WHERE n.z <= p.z)
WITH p.z + 1 AS risk_level
RETURN sum (risk_level) AS part1;

// part 2

// delete plateau points
MATCH (p:Point) WHERE p.z = 9
DETACH DELETE p;

// compute connected components as bassins
// (GDS gds.graph.create + gds.wcc.write -> min-label propagation in a fixed-point loop,
//  written to the same bassinId property)
MATCH (p:Point) SET p.bassinId = p.y * 1000 + p.x;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (p:Point)-[:NEXT_TO]-(n:Point)
  WITH p, min(n.bassinId) AS m
  WHERE m < p.bassinId
  SET p.bassinId = m
  RETURN CASE count(*) WHEN 0 THEN 1/0 ELSE count(*) END AS changed
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

// compute product of 3 largest bassin sizes
MATCH (p:Point)
WITH count(p) AS bassin_size, p.bassinId as bassin_id
ORDER BY bassin_size DESC LIMIT 3
WITH collect(bassin_size) AS sizes
RETURN reduce (prod=1, s IN sizes | prod * s) AS part2;
