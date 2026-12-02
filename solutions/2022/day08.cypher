// Advent of Code 2022 - Day 8: Treetop Tree House  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/8
// Port: LOAD CSV + linenumber() -> UNWIND range over split($data, '\n'); apoc.nodes.link -> UNWIND range + CREATE;
// apoc.periodic.commit -> fixed-point loop; apoc.coll.max -> coll.max.

MATCH (n) DETACH DELETE n;

CREATE INDEX tree_row_col
IF NOT EXISTS
FOR (t:Tree) ON (t.row, t.col);

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines)-1) AS row
WITH row, [h IN split(lines[row], '')|toInteger(h)] AS tHeights
WITH row, [ix IN range(0, size(tHeights)-1)|{row: row, col: ix, height: tHeights[ix]}] AS tHeights
FOREACH (th IN tHeights | CREATE (t:Tree) SET t=th);

CYPHER 25
MATCH (anyTree:Tree)
WITH DISTINCT anyTree.row AS row
ORDER BY row
MATCH (t:Tree {row: row})
WITH row, t ORDER BY row, t.col
WITH row, collect(t) AS rowTrees
UNWIND range(0, size(rowTrees)-2) AS i
WITH rowTrees[i] AS a, rowTrees[i+1] AS b
CREATE (a)-[:EAST_NEIGHBOR]->(b);

CYPHER 25
MATCH (anyTree:Tree)
WITH DISTINCT anyTree.col AS col
ORDER BY col
MATCH (t:Tree {col: col})
WITH col, t ORDER BY col, t.row
WITH col, collect(t) AS colTrees
UNWIND range(0, size(colTrees)-2) AS i
WITH colTrees[i] AS a, colTrees[i+1] AS b
CREATE (a)-[:SOUTH_NEIGHBOR]->(b);

MATCH (t:Tree)
WHERE NOT EXISTS {(t)-[:EAST_NEIGHBOR]->()}
SET t.east_horizon_height = -1;

MATCH (t:Tree)
WHERE NOT EXISTS {(t)<-[:EAST_NEIGHBOR]-()}
SET t.west_horizon_height = -1;

MATCH (t:Tree)
WHERE NOT EXISTS {(t)-[:SOUTH_NEIGHBOR]->()}
SET t.south_horizon_height = -1;

MATCH (t:Tree)
WHERE NOT EXISTS {(t)<-[:SOUTH_NEIGHBOR]-()}
SET t.north_horizon_height = -1;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (t:Tree)-[:EAST_NEIGHBOR]->(n:Tree)
  WHERE t.east_horizon_height IS null
  AND n.east_horizon_height IS NOT null
  SET t.east_horizon_height = coll.max([n.height, n.east_horizon_height])
  WITH count(t) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS east_rounds;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (t:Tree)<-[:EAST_NEIGHBOR]-(n:Tree)
  WHERE t.west_horizon_height IS null
  AND n.west_horizon_height IS NOT null
  SET t.west_horizon_height = coll.max([n.height, n.west_horizon_height])
  WITH count(t) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS west_rounds;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (t:Tree)-[:SOUTH_NEIGHBOR]->(n:Tree)
  WHERE t.south_horizon_height IS null
  AND n.south_horizon_height IS NOT null
  SET t.south_horizon_height = coll.max([n.height, n.south_horizon_height])
  WITH count(t) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS south_rounds;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (t:Tree)<-[:SOUTH_NEIGHBOR]-(n:Tree)
  WHERE t.north_horizon_height IS null
  AND n.north_horizon_height IS NOT null
  SET t.north_horizon_height = coll.max([n.height, n.north_horizon_height])
  WITH count(t) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS north_rounds;

MATCH (visibleTree:Tree)
WHERE any(h IN
    [
        visibleTree.north_horizon_height,
        visibleTree.south_horizon_height,
        visibleTree.east_horizon_height,
        visibleTree.west_horizon_height
    ]
    WHERE visibleTree.height > h)
RETURN count(visibleTree) AS part1;

// ---------- Part 2 ----------
// The original ran each direction as one statement over all trees; on Relate its ORDER BY over ~490k
// path rows hits the 256 MB single-value limit (see findings), so the same body runs per tree in CALL (n).
CYPHER 25
MATCH (n:Tree)
CALL (n) {
  MATCH p=(n)-[:SOUTH_NEIGHBOR*0..]->()
  WITH n, nodes(p) AS no
  WHERE all(ix IN range(1, size(no)-2)  WHERE no[ix].height < n.height)
  WITH n, no, size(no)-1 AS viewing_distance
  ORDER BY viewing_distance DESC
  WITH n, collect(viewing_distance) AS viewing_distances
  SET n.south_horizon_height = viewing_distances[0]
};

CYPHER 25
MATCH (n:Tree)
CALL (n) {
  MATCH p=(n)<-[:SOUTH_NEIGHBOR*0..]-()
  WITH n, nodes(p) AS no
  WHERE all(ix IN range(1, size(no)-2)  WHERE no[ix].height < n.height)
  WITH n, no, size(no)-1 AS viewing_distance
  ORDER BY viewing_distance DESC
  WITH n, collect(viewing_distance) AS viewing_distances
  SET n.north_horizon_height = viewing_distances[0]
};

CYPHER 25
MATCH (n:Tree)
CALL (n) {
  MATCH p=(n)-[:EAST_NEIGHBOR*0..]->()
  WITH n, nodes(p) AS no
  WHERE all(ix IN range(1, size(no)-2)  WHERE no[ix].height < n.height)
  WITH n, no, size(no)-1 AS viewing_distance
  ORDER BY viewing_distance DESC
  WITH n, collect(viewing_distance) AS viewing_distances
  SET n.east_horizon_height = viewing_distances[0]
};

CYPHER 25
MATCH (n:Tree)
CALL (n) {
  MATCH p=(n)<-[:EAST_NEIGHBOR*0..]-()
  WITH n, nodes(p) AS no
  WHERE all(ix IN range(1, size(no)-2)  WHERE no[ix].height < n.height)
  WITH n, no, size(no)-1 AS viewing_distance
  ORDER BY viewing_distance DESC
  WITH n, collect(viewing_distance) AS viewing_distances
  SET n.west_horizon_height = viewing_distances[0]
};

MATCH (n:Tree)
SET n.scenic_score =
    n.north_horizon_height *
    n.south_horizon_height *
    n.east_horizon_height *
    n.west_horizon_height;

MATCH (n:Tree)
RETURN max(n.scenic_score) AS part2;
