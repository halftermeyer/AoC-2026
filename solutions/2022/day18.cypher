// Advent of Code 2022 - Day 18: Boiling Boulders  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/18
// Port: LOAD CSV -> split($data, '\n') + split(line, ','); apoc.periodic.iterate(DETACH DELETE) -> CALL IN
// TRANSACTIONS; apoc.nodes.link -> UNWIND range + CREATE; GDS projection + gds.wcc.write (component of the
// outside water) -> breadth-first fixed-point loop from (-1,-1,-1) marking :Reached; the cubes the original
// found in another component are the unreached ones.

// ===================== PART 1 =====================
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

CREATE CONSTRAINT cube_x_y_z
IF NOT EXISTS
FOR (c:Cube) REQUIRE (c.x,c.y,c.z) IS NODE KEY;

CREATE RANGE INDEX index_name
IF NOT EXISTS
FOR ()-[r:CONSECUTIVE]-() ON (r.dist);

UNWIND split($data, '\n') AS line
WITH split(line, ',') AS line
WITH toInteger(line[0]) AS x, toInteger(line[1]) AS y, toInteger(line[2]) AS z
CREATE (:Cube {x: x,y: y,z: z});

MATCH (c:Cube)
WITH DISTINCT c.x AS x_max ORDER BY x_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, c.y AS y_max ORDER BY y_max DESC LIMIT 1
UNWIND range(0, x_max) AS x
UNWIND range(0, y_max) AS y
WITH x, y
MATCH (c:Cube) WHERE c.x=x AND c.y=y
WITH x, y, c, c.z AS z ORDER BY z
WITH x, y, collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:ZCONSECUTIVE]->(b);

MATCH (c:Cube)
WITH DISTINCT c.x AS x_max ORDER BY x_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, c.z AS z_max ORDER BY z_max DESC LIMIT 1
UNWIND range(0, x_max) AS x
UNWIND range(0, z_max) AS z
WITH x, z
MATCH (c:Cube) WHERE c.x=x AND c.z=z
WITH x, z, c, c.y AS y ORDER BY y
WITH x, z,collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:YCONSECUTIVE]->(b);

MATCH (c:Cube)
WITH DISTINCT c.y AS y_max ORDER BY y_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT y_max, c.z AS z_max ORDER BY z_max DESC LIMIT 1
UNWIND range(0, y_max) AS y
UNWIND range(0, z_max) AS z
WITH y, z
MATCH (c:Cube) WHERE c.y=y AND c.z=z
WITH y, z, c, c.x AS x ORDER BY x
WITH y, z, collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:XCONSECUTIVE]->(b);

MATCH (c1:Cube)-[:XCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"x", dist:c2.x-c1.x}]->(c2);

MATCH (c1:Cube)-[:YCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"y", dist:c2.y-c1.y}]->(c2);

MATCH (c1:Cube)-[:ZCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"z", dist:c2.z-c1.z}]->(c2);

MATCH ()-[r:CONSECUTIVE WHERE r.dist = 1]->()
WITH count(r) AS adjacencies
MATCH (c:Cube)
WITH adjacencies, count(c) AS cubes
RETURN 6*cubes - 2*adjacencies AS part1;

// ===================== PART 2 =====================
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

UNWIND split($data, '\n') AS line
WITH split(line, ',') AS line
WITH toInteger(line[0]) AS x, toInteger(line[1]) AS y, toInteger(line[2]) AS z
CREATE (:Cube {x: x,y: y,z: z});

MATCH (c:Cube)
SET c:Lava;

MATCH (c:Cube)
WITH DISTINCT c.x AS x_max ORDER BY x_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, c.y AS y_max ORDER BY y_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, y_max, c.z AS z_max ORDER BY z_max DESC LIMIT 1
UNWIND range(-1, x_max+1) AS x
UNWIND range(-1, y_max+1) AS y
UNWIND range(-1, z_max+1) AS z
MERGE (:Cube {x: x, y: y, z: z});

MATCH (c:Cube)
WITH DISTINCT c.x AS x_max ORDER BY x_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, c.y AS y_max ORDER BY y_max DESC LIMIT 1
UNWIND range(-1, x_max+1) AS x
UNWIND range(-1, y_max+1) AS y
WITH x, y
MATCH (c:Cube) WHERE c.x=x AND c.y=y
WITH x, y, c, c.z AS z ORDER BY z
WITH x, y, collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:ZCONSECUTIVE]->(b);

MATCH (c:Cube)
WITH DISTINCT c.x AS x_max ORDER BY x_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, c.z AS z_max ORDER BY z_max DESC LIMIT 1
UNWIND range(-1, x_max+1) AS x
UNWIND range(-1, z_max+1) AS z
WITH x, z
MATCH (c:Cube) WHERE c.x=x AND c.z=z
WITH x, z, c, c.y AS y ORDER BY y
WITH x, z,collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:YCONSECUTIVE]->(b);

MATCH (c:Cube)
WITH DISTINCT c.y AS y_max ORDER BY y_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT y_max, c.z AS z_max ORDER BY z_max DESC LIMIT 1
UNWIND range(-1, y_max+1) AS y
UNWIND range(-1, z_max+1) AS z
WITH y, z
MATCH (c:Cube) WHERE c.y=y AND c.z=z
WITH y, z, c, c.x AS x ORDER BY x
WITH y, z, collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:XCONSECUTIVE]->(b);

MATCH (c1:Cube)-[:XCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"x", dist:c2.x-c1.x}]->(c2);

MATCH (c1:Cube)-[:YCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"y", dist:c2.y-c1.y}]->(c2);

MATCH (c1:Cube)-[:ZCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"z", dist:c2.z-c1.z}]->(c2);

MATCH (c:Cube&Lava) REMOVE c:Cube;

// gds.graph.project('water', 'Cube', 'CONSECUTIVE') + gds.wcc.write -> BFS from the outside corner
MATCH (c:Cube {x:-1, y:-1, z:-1})
SET c:Reached:Frontier;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (f:Frontier)
  REMOVE f:Frontier
  WITH f
  MATCH (f)-[:CONSECUTIVE]-(n:Cube&!Reached)
  SET n:Reached:Frontier
  WITH count(DISTINCT n) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS bfs_rounds;

MATCH (c:Cube&!Reached)
SET c:Lava;

MATCH (n:!Lava) DETACH DELETE n;
MATCH (n) SET n:Cube;
MATCH ()-[r]->() DELETE r;

MATCH (c:Cube)
WITH DISTINCT c.x AS x_max ORDER BY x_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, c.y AS y_max ORDER BY y_max DESC LIMIT 1
UNWIND range(0, x_max) AS x
UNWIND range(0, y_max) AS y
WITH x, y
MATCH (c:Cube) WHERE c.x=x AND c.y=y
WITH x, y, c, c.z AS z ORDER BY z
WITH x, y, collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:ZCONSECUTIVE]->(b);

MATCH (c:Cube)
WITH DISTINCT c.x AS x_max ORDER BY x_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT x_max, c.z AS z_max ORDER BY z_max DESC LIMIT 1
UNWIND range(0, x_max) AS x
UNWIND range(0, z_max) AS z
WITH x, z
MATCH (c:Cube) WHERE c.x=x AND c.z=z
WITH x, z, c, c.y AS y ORDER BY y
WITH x, z,collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:YCONSECUTIVE]->(b);

MATCH (c:Cube)
WITH DISTINCT c.y AS y_max ORDER BY y_max DESC LIMIT 1
MATCH (c:Cube)
WITH DISTINCT y_max, c.z AS z_max ORDER BY z_max DESC LIMIT 1
UNWIND range(0, y_max) AS y
UNWIND range(0, z_max) AS z
WITH y, z
MATCH (c:Cube) WHERE c.y=y AND c.z=z
WITH y, z, c, c.x AS x ORDER BY x
WITH y, z, collect(c) AS cubes
UNWIND range(0, size(cubes)-2) AS i
WITH cubes[i] AS a, cubes[i+1] AS b
CREATE (a)-[:XCONSECUTIVE]->(b);

MATCH (c1:Cube)-[:XCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"x", dist:c2.x-c1.x}]->(c2);

MATCH (c1:Cube)-[:YCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"y", dist:c2.y-c1.y}]->(c2);

MATCH (c1:Cube)-[:ZCONSECUTIVE]->(c2:Cube)
MERGE (c1)-[:CONSECUTIVE {axis:"z", dist:c2.z-c1.z}]->(c2);

MATCH ()-[r:CONSECUTIVE WHERE r.dist = 1]->()
WITH count(r) AS adjacencies
MATCH (c:Cube)
WITH adjacencies, count(c) AS cubes
RETURN 6*cubes - 2*adjacencies AS part2;
