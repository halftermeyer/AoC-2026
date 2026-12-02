// Advent of Code 2021 - Day 15: Chiton  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/15
// The original has two alternative loaders (part 1 grid / 5x5 tiled part 2 grid) feeding the same
// relationships + GDS Dijkstra; here they run one after the other.
// GDS (gds.graph.create + gds.shortestPath.dijkstra.stream) -> frontier relaxation in a fixed-point
// loop (level-synchronous Bellman-Ford), writing a dist property.

// (apoc.periodic.commit batched delete -> CALL IN TRANSACTIONS)
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

// part 1 loader (LOAD CSV + linenumber() -> split($data) + index)
CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS ix
WITH [x IN split(lines[ix],'') | toInteger(x)] AS line, ix + 1 AS line_no
WITH line_no, line
FOREACH (col_no IN range(0, size(line)-1) |
    CREATE (:Cell {x: col_no, y: line_no, risk: line[col_no]})
)
RETURN count(line) AS _;

// create horizontal rels
MATCH (l:Cell), (r:Cell)
WHERE l.y = r.y AND l.x + 1 = r.x
CREATE (l)-[:NEXT_TO {dir: "horizontal", risk: r.risk}]->(r)
CREATE (r)-[:NEXT_TO {dir: "horizontal", risk: l.risk}]->(l);
// create vertical rels
MATCH (u:Cell), (d:Cell)
WHERE u.y + 1 = d.y AND u.x = d.x
CREATE (u)-[:NEXT_TO {dir: "vertical", risk: d.risk}]->(d)
CREATE (d)-[:NEXT_TO {dir: "vertical", risk: u.risk}]->(u);

// source / target as in the original
MATCH (n:Cell)
WITH [min(n.x), min(n.y)] AS top_left_cell,
  [max(n.x), max(n.y)] AS bottom_right_cell
MATCH (source:Cell), (target:Cell)
WHERE source.x = top_left_cell[0]
  AND source.y = top_left_cell[1]
  AND target.x = bottom_right_cell[0]
  AND target.y = bottom_right_cell[1]
SET source.dist = 0, source:Frontier, target:Target;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (a:Frontier)
  REMOVE a:Frontier
  WITH a
  MATCH (a)-[r:NEXT_TO]->(b)
  WHERE b.dist IS NULL OR a.dist + r.risk < b.dist
  WITH b, min(a.dist + r.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS improved
  RETURN CASE WHEN improved = 0 THEN 1/0 ELSE improved END AS improved
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (t:Target) RETURN toInteger(t.dist) AS part1;

// part 2
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

// part 2 loader (apoc.coll.flatten -> coll.flatten)
CYPHER 25
UNWIND split($data, '\n') AS line
WITH [x IN split(line,'') | toInteger(x)] AS line
WITH coll.flatten([added_risk IN range(0,4) |
  [x IN line | 1 + (x - 1 + added_risk) % 9]]) AS line
WITH collect(line) AS lines
WITH [added_risk IN range(0,4) | [line IN lines |
  [x IN line |1+( x - 1 + added_risk) % 9]]] AS lines
WITH coll.flatten(lines) AS lines
WITH [line_no IN range(0, size(lines)-1) | [line_no, lines[line_no]]] AS lines
UNWIND lines AS line
WITH line[0] AS line_no, line[1] AS line
FOREACH (col_no IN range(0, size(line)-1) |
    CREATE (:Cell {x: col_no, y: line_no, risk: line[col_no]})
)
RETURN count(line) AS _;

// The original's 4 directed NEXT_TO {dir, risk} per neighbour pair (1M relationships with 2 properties)
// do not fit in 1.5 GB with the 250k cells (the horizontal pass alone took 60 s by value join):
// one property-less NEXT_TO per pair, found through a composite index, walked both ways (risk read from
// the target cell).
CREATE INDEX cell_xy IF NOT EXISTS FOR (c:Cell) ON (c.x, c.y);

// (batched: one 250k-relationship transaction peaks ~600 MB higher than batches of 10000)
MATCH (l:Cell)
CALL (l) {
  MATCH (r:Cell {x: l.x + 1, y: l.y})
  CREATE (l)-[:NEXT_TO]->(r)
} IN TRANSACTIONS OF 10000 ROWS;

MATCH (u:Cell)
CALL (u) {
  MATCH (d:Cell {x: u.x, y: u.y + 1})
  CREATE (u)-[:NEXT_TO]->(d)
} IN TRANSACTIONS OF 10000 ROWS;

MATCH (n:Cell)
WITH [min(n.x), min(n.y)] AS top_left_cell,
  [max(n.x), max(n.y)] AS bottom_right_cell
MATCH (source:Cell), (target:Cell)
WHERE source.x = top_left_cell[0]
  AND source.y = top_left_cell[1]
  AND target.x = bottom_right_cell[0]
  AND target.y = bottom_right_cell[1]
SET source.dist = 0, source:Frontier, target:Target;

// On this grid the level-synchronous loop of part 1 re-relaxes cells many times; the writes of a
// CALL IN TRANSACTIONS statement are not reclaimed until it ends, and it passed 1.5 GB. So part 2 expands
// only the frontier cells at the smallest distance (Dijkstra by distance buckets: each cell expanded
// once), and the loop is cut into statements of 250 rounds (a statement after convergence breaks at once).
CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 250) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  WITH min(f.dist) AS m
  MATCH (a:Frontier) WHERE a.dist = m
  REMOVE a:Frontier
  WITH a
  OPTIONAL MATCH (a)-[:NEXT_TO]-(b)
  WHERE b.dist IS NULL OR a.dist + b.risk < b.dist
  WITH b, min(a.dist + b.risk) AS d
  SET b.dist = d, b:Frontier
  WITH count(*) AS _
  RETURN CASE WHEN COUNT { (:Frontier) } = 0 THEN 1/0 ELSE 1 END AS more
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (t:Target) RETURN toInteger(t.dist) AS part2;
