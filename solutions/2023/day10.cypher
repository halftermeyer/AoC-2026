// Advent of Code 2023 - Day 10: Pipe Maze  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/10
// Example = the second "more complex loop" (part 1: 8). Example 2 = the last part 2 example (part 2: 10).
// Port: $lines / $width and the per-line Python loop -> computed from $data, one UNWIND row per line;
// apoc.nodes.link -> UNWIND range + CREATE; $connectable (Python dict) -> map literal.
// GDS: gds.allShortestPaths.dijkstra.stream from S (max totalCost) -> breadth-first fixed-point loop writing
// p.dist (unit weights); gds.wcc.write on 'giant_cycle' (the component of S) -> the tiles the BFS reached;
// gds.wcc.write on 'regions' (non-Border points over ADJACENT) -> flood fill from the non-Border points of the
// grid's edge, writing region = 0 (the only region the final query can match); other regions keep region null,
// so the final query (unchanged) counts them as interior.

CREATE INDEX point_row_col IF NOT EXISTS
FOR (p:Point) ON (p.row, p.col);

// anticipating part 2, we build a grid with smaller girth
CYPHER 25
LET lines = size(split($data, '\n')), width = size(split($data, '\n')[0])
UNWIND RANGE (0, 2*(lines-1)) AS row
UNWIND RANGE (0, 2*(width-1)) AS col
CALL {
WITH row, col
MERGE (:Point {row:row/2.0, col:col/2.0})
} IN TRANSACTIONS OF 10000 ROWS;

MATCH (p:Point)
WITH p.row AS row, p.col AS col, p
ORDER BY col
WITH row, collect(p) AS point_row
CALL {
    WITH point_row
    UNWIND range(0, size(point_row) - 2) AS ix
    WITH point_row[ix] AS a, point_row[ix + 1] AS b
    CREATE (a)-[:ADJACENT]->(b)
} IN TRANSACTIONS OF 10 ROWS;

MATCH (p:Point)
WITH p.row AS row, p.col AS col, p
ORDER BY row
WITH col, collect(p) AS point_col
CALL {
    WITH point_col
    UNWIND range(0, size(point_col) - 2) AS ix
    WITH point_col[ix] AS a, point_col[ix + 1] AS b
    CREATE (a)-[:ADJACENT]->(b)
} IN TRANSACTIONS OF 10 ROWS;

CYPHER 25
LET all_lines = split($data, '\n')
UNWIND range(0, size(all_lines) - 1) AS row
WITH all_lines[row] AS line, row
WITH split(line, '') AS line, row
WITH [ix IN range(0, size(line)-1) | [ix, line[ix]]] AS line, row
UNWIND line AS col_sym
MATCH (p:Point {row:row, col:col_sym[0]})
SET p:Tile, p.sym=col_sym[1];

MATCH (ref:Point:Tile)
CALL{ WITH ref
MATCH (east:Point:Tile WHERE east.row = ref.row and east.col = ref.col + 1)
MERGE (ref)-[:HAS_NEIGHBOR {dir:'E'}]->(east)
MERGE (ref)<-[:HAS_NEIGHBOR {dir:'W'}]-(east)
} IN TRANSACTIONS OF 1000 ROWS;

MATCH (ref:Point:Tile)
CALL{ WITH ref
MATCH (south:Point:Tile WHERE south.col = ref.col and south.row = ref.row + 1)
MERGE (ref)-[:HAS_NEIGHBOR {dir:'S'}]->(south)
MERGE (ref)<-[:HAS_NEIGHBOR {dir:'N'}]-(south)
} IN TRANSACTIONS OF 1000 ROWS;

WITH {`|`: ['N', 'S'], `-`: ['E', 'W'], L: ['N', 'E'], J: ['N', 'W'], `7`: ['S', 'W'], F: ['S', 'E'],
      `.`: [], S: ['N', 'S', 'E', 'W']} AS connectable
MATCH (p:Tile)-[r:HAS_NEIGHBOR WHERE NOT r.dir IN connectable[p.sym]]->()
DELETE r;

MATCH (a:Point)-[r:HAS_NEIGHBOR]->(b:Point)
WHERE NOT EXISTS {(b)-[:HAS_NEIGHBOR]->(a)}
SET r.toDelete = TRUE;

MATCH ()-[r {toDelete:TRUE}]->() DELETE r;

// gds.allShortestPaths.dijkstra.stream('giant_cycle', {sourceNode: S}) -> BFS on HAS_NEIGHBOR
MATCH (source:Point {sym: 'S'})
SET source.dist = 0, source:Frontier;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (a:Frontier)
  REMOVE a:Frontier
  WITH a
  MATCH (a)-[:HAS_NEIGHBOR]->(b:Point)
  WHERE b.dist IS NULL
  SET b.dist = a.dist + 1, b:Frontier
  WITH count(DISTINCT b) AS n
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS bfs_rounds;

MATCH (p:Point)
RETURN toInteger(max(p.dist)) AS part1;

// the last (rolled-back) round leaves the far end of the loop labelled
MATCH (f:Frontier) REMOVE f:Frontier;

// gds.wcc.write(giant_cycle) + "tile.pipe_cc = source.pipe_cc" -> the tiles the BFS reached
MATCH (tile:Tile WHERE tile.dist IS NOT NULL)
SET tile:Border;

MATCH (a:Tile:Border)-[:ADJACENT]->(fp)-[:ADJACENT]->(b:Tile:Border)
WHERE EXISTS {(a)-[:HAS_NEIGHBOR]-(b)}
CALL {
WITH fp
SET fp:Border
} IN TRANSACTIONS OF 1000 ROWS;

MATCH (p:Point)
WITH p, p.col AS col, p.row AS row
WITH [min(col),max(col)] AS ext_col, [min(row),max(row)] AS ext_row
MATCH (p:Point)
WHERE p.row IN ext_row OR p.col IN ext_col
SET p:ExteriorOrBorder;

// gds.wcc.write(regions) -> flood fill (undirected ADJACENT, non-Border points) from the edge
MATCH (p:Point&ExteriorOrBorder&!Border)
SET p.region = 0, p:Frontier;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (a:Frontier)
  REMOVE a:Frontier
  WITH a
  MATCH (a)-[:ADJACENT]-(b:Point&!Border)
  WHERE b.region IS NULL
  SET b.region = 0, b:Frontier
  WITH count(DISTINCT b) AS n
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS flood_rounds;

MATCH (inter:Tile&!Border)
WHERE NOT EXISTS {(ext:Point&ExteriorOrBorder {region:inter.region})}
SET inter:Interior
RETURN count(inter) AS part2;
