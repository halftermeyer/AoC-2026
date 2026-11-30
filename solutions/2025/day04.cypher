// Advent of Code 2025 - Day 4  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/4

CREATE CONSTRAINT pos_row_coll IF NOT EXISTS FOR (p:Position) REQUIRE (p.row_ix, p.coll_ix) IS NODE KEY;
CREATE INDEX pos_mark IF NOT EXISTS FOR (p:Position) ON (p.mark);

CYPHER 25

LET grid = [row IN split($data, '\n') | split(row, '')]
CALL (grid) {
  UNWIND range(0, size(grid)-1) AS row_ix
  UNWIND range(0, size(grid[0])-1) AS coll_ix
  MERGE (p:Position {row_ix:row_ix, coll_ix:coll_ix})
    SET p.mark = grid[row_ix][coll_ix]
  }

MATCH (p:Position)
CALL (p) {
    MATCH (neigh:Position)
    WHERE p.row_ix-1 <= neigh.row_ix <= p.row_ix+1
    AND p.coll_ix-1 <= neigh.coll_ix <= p.coll_ix+1
    AND p <> neigh
    AND elementId(p) < elementId(neigh)
    MERGE (p)-[:NEIGHBOR]->(neigh)
  }

MATCH (p:Position {mark: '@'})
WITH p, count {(p)-[:NEIGHBOR]-(x WHERE x.mark = '@')} AS neigh_num
WHERE neigh_num < 4
RETURN count(p) AS part1;

CYPHER 25
UNWIND range(1,1_000_000) AS loopx
CALL (loopx) {
  MATCH (pos:Position {mark: '@'})
  WITH pos, count {(pos)-[:NEIGHBOR]-(x WHERE x.mark = '@')} AS neigh_num
  WHERE neigh_num < 4
  SET pos.mark = 'x'
  WITH count(pos) AS num_x
  RETURN CASE num_x WHEN 0 THEN 1/0 ELSE num_x END AS num_x
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN sum(num_x) AS part2;

// --- disabled: needs GDS (not in Relate)
// CYPHER 25
// 
// MATCH (source:Position {mark: '@'})-[r:NEIGHBOR]->(target:Position{mark: '@'})
// RETURN gds.graph.project(
//   'graph',
//   source,
//   target,
//   {},
//   { undirectedRelationshipTypes: ['*'] }
// ) AS g
// 
// 
// NEXT
// 
// CALL gds.kcore.stream('graph')
// YIELD nodeId, coreValue
// FILTER coreValue < 4
// RETURN gds.util.asNode(nodeId) AS cell, coreValue
// ORDER BY coreValue ASC, cell DESC
// 
// NEXT
// 
// RETURN count(cell) AS part2
