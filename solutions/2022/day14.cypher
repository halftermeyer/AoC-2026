// Advent of Code 2022 - Day 14: Regolith Reservoir  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/14
// Port: LOAD CSV FIELDTERMINATOR "\n" -> split($data, '\n'); apoc.nodes.link -> UNWIND range + CREATE;
// apoc.periodic.commit(apoc.cypher.runMany(3 statements)) -> fixed-point loop whose body runs the three
// statements as sequential CALL {} blocks; apoc.periodic.commit -> fixed-point loop.
// Part 1 and part 2 each start from an empty graph, as in the original.

// ===================== PART 1 =====================
MATCH (n) DETACH DELETE n;

CREATE CONSTRAINT scanpoint_x_y
IF NOT EXISTS
FOR (p:ScanPoint) REQUIRE (p.x, p.y) IS NODE KEY;

CREATE CONSTRAINT point_x_y
IF NOT EXISTS
FOR (p:Point) REQUIRE (p.x, p.y) IS NODE KEY;

// PARSE DATA
CYPHER 25
UNWIND split($data, '\n') AS line
WITH line WHERE line <> ''
WITH split(line, " -> ") AS points
WITH [p IN points | [z IN split(p, ',') | toInteger(z)]] AS points
WITH [p IN points | {x:p[0], y:p[1]}] AS points
WITH [ix IN range(0, size(points)-2) |
    {src:points[ix], tgt:points[ix+1]}] AS rels
UNWIND rels AS rel
MERGE (src:ScanPoint {x:rel.src.x, y:rel.src.y})
MERGE (tgt:ScanPoint {x:rel.tgt.x, y:rel.tgt.y})
SET src:Point, tgt:Point
MERGE (src)-[:LINES_TO]->(tgt);

// CREATE GRID
MATCH (s:ScanPoint)
WITH max(s.x) AS max_x, min(s.x) AS min_x, max(s.y) AS max_y
UNWIND range (min_x-1, max_x+1) AS x
UNWIND range (0, max_y+1) AS y
MERGE (:Point {x:x, y:y});

MATCH (p:Point)
WITH p.x AS x, p.y AS y, p
ORDER BY x, y
WITH x, collect(p) AS v_line
UNWIND range(0, size(v_line)-2) AS i
WITH v_line[i] AS a, v_line[i+1] AS b
CREATE (a)-[:DOWN]->(b);

MATCH (p:Point)
WITH p.x AS x, p.y AS y, p
ORDER BY y, x
WITH y, collect(p) AS v_line
UNWIND range(0, size(v_line)-2) AS i
WITH v_line[i] AS a, v_line[i+1] AS b
CREATE (a)-[:RIGHT]->(b);

// CREATE ROCK
CALL {
MATCH p=(sp1:Point)-[:DOWN*1..]->(sp2:Point)
WHERE EXISTS {(sp1)-[:LINES_TO]-(sp2)}
RETURN p
UNION
MATCH p=(sp1:Point)-[:RIGHT*1..]->(sp2:Point)
WHERE EXISTS {(sp1)-[:LINES_TO]-(sp2)}
RETURN p
}
FOREACH (p IN nodes(p) | SET p:Rock);

// CREATE POURING SOURCE
MATCH (p:Point {x:500,y:0})
SET p:PouringSource;

// LOCALIZE ENDLESS VOID
MATCH (p:Point)
WITH p.y AS y, collect(p) AS points
ORDER bY y DESC LIMIT 1
FOREACH (p IN points | SET p:EndlessVoid);

// SET FALLING ORDER
MATCH (src:Point&!Rock)-[:DOWN]->(tgt:Point&!Rock)
MERGE (src)-[:FALLS {priority_weight: 0}]->(tgt);

MATCH (src:Point&!Rock)-[:DOWN]->()<-[:RIGHT]-(tgt:Point&!Rock)
MERGE (src)-[:FALLS {priority_weight: 1}]->(tgt);

MATCH (src:Point&!Rock)-[:DOWN]->()-[:RIGHT]->(tgt:Point&!Rock)
MERGE (src)-[:FALLS {priority_weight: 2}]->(tgt);

//////////// COMPUTE FALL /////////////////
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // Relate workaround (see findings): the original deleted every BEST_FALL and rebuilt them all for each
  // grain (~2 x 10^4 relationship writes per grain); that ran out of the 1.5 GB budget. Only the BEST_FALL
  // whose FALLS was deleted by the previous grain is dropped and rebuilt (same result: a point only loses
  // FALLS options, so its best remaining option is unchanged unless it was the deleted one).
  CALL {
    MATCH (a)-[r:BEST_FALL]->(b)
    WHERE NOT EXISTS {(a)-[:FALLS]->(b)}
    DELETE r
  }
  CALL {
    MATCH (src:Point)-[r:FALLS]->()
    WHERE NOT EXISTS {(src)-[:BEST_FALL]->()}
    WITH src, r.priority_weight AS pw, r
    ORDER BY pw
    WITH src, collect(r)[0] AS r
    WITH src, endNode(r) AS tgt
    MERGE (src)-[:BEST_FALL]->(tgt)
  }
  MATCH path=(src:PouringSource)-[:BEST_FALL*]->(stop:Point&!EndlessVoid)
  WHERE NOT EXISTS{ (stop)-[:FALLS]->() }
  SET stop:Rest
  WITH stop
  MATCH (stop)-[r:FALLS]-()
  DELETE r
  WITH count(stop) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS grains;

////////// GET RESULT ////////
MATCH (n:Rest) RETURN count(n) AS part1;

// ===================== PART 2 =====================
MATCH (n) DETACH DELETE n;

// PARSE DATA
CYPHER 25
UNWIND split($data, '\n') AS line
WITH line WHERE line <> ''
WITH split(line, " -> ") AS points
WITH [p IN points | [z IN split(p, ',') | toInteger(z)]] AS points
WITH [p IN points | {x:p[0], y:p[1]}] AS points
WITH [ix IN range(0, size(points)-2) |
    {src:points[ix], tgt:points[ix+1]}] AS rels
UNWIND rels AS rel
MERGE (src:ScanPoint {x:rel.src.x, y:rel.src.y})
MERGE (tgt:ScanPoint {x:rel.tgt.x, y:rel.tgt.y})
SET src:Point, tgt:Point
MERGE (src)-[:LINES_TO]->(tgt);

// CREATE GRID
MATCH (s:ScanPoint)
WITH max(s.x) AS max_x, min(s.x) AS min_x, max(s.y) AS max_y
UNWIND range (min_x-(max_y+1), max_x+(max_y+1)) AS x
UNWIND range (0, max_y+2) AS y
MERGE (:Point {x:x, y:y});

MATCH (p:Point)
WITH p.x AS x, p.y AS y, p
ORDER BY x, y
WITH x, collect(p) AS v_line
UNWIND range(0, size(v_line)-2) AS i
WITH v_line[i] AS a, v_line[i+1] AS b
CREATE (a)-[:DOWN]->(b);

MATCH (p:Point)
WITH p.x AS x, p.y AS y, p
ORDER BY y, x
WITH y, collect(p) AS v_line
UNWIND range(0, size(v_line)-2) AS i
WITH v_line[i] AS a, v_line[i+1] AS b
CREATE (a)-[:RIGHT]->(b);

// CREATE ROCK
CALL {
MATCH p=(sp1:Point)-[:DOWN*1..]->(sp2:Point)
WHERE EXISTS {(sp1)-[:LINES_TO]-(sp2)}
RETURN p
UNION
MATCH p=(sp1:Point)-[:RIGHT*1..]->(sp2:Point)
WHERE EXISTS {(sp1)-[:LINES_TO]-(sp2)}
RETURN p
}
FOREACH (p IN nodes(p) | SET p:Rock);

// CREATE POURING SOURCE
MATCH (p:Point {x:500,y:0})
SET p:PouringSource;

// ENDLESS VOID IS NOW ROCK
MATCH (p:Point)
WITH p.y AS y, collect(p) AS points
ORDER bY y DESC LIMIT 1
FOREACH (p IN points | SET p:Rock);

// SET FALLING ORDER
MATCH (src:Point&!Rock)-[:DOWN]->(tgt:Point&!Rock)
MERGE (src)-[:FALLS {priority_weight: 0}]->(tgt);

MATCH (src:Point&!Rock)-[:DOWN]->()<-[:RIGHT]-(tgt:Point&!Rock)
MERGE (src)-[:FALLS {priority_weight: 1}]->(tgt);

MATCH (src:Point&!Rock)-[:DOWN]->()-[:RIGHT]->(tgt:Point&!Rock)
MERGE (src)-[:FALLS {priority_weight: 2}]->(tgt);

//////////// COMPUTE POURING SOURCE TRANSITIVE FALL CLOSURE /////////////////
MATCH (p:PouringSource)
SET p:Rest;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (sand:Rest)-[:FALLS]->(p:Point&!Rest)
  WITH DISTINCT p
  SET p:Rest
  WITH count(p) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (n:Rest) RETURN count(n) AS part2;
