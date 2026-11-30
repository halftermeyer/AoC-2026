// Advent of Code 2025 - Day 9  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/9

CREATE CONSTRAINT red_tile_row_col IF NOT EXISTS FOR (t:Red) REQUIRE (t.row_ix, t.col_ix) IS NODE KEY;
CREATE CONSTRAINT tile_row_col IF NOT EXISTS FOR (t:Tile) REQUIRE (t.row_ix, t.col_ix) IS NODE KEY;

// Step 1: Create every possible Tile node (we need the whole rectangle)
CYPHER 25
LET row_ixes = [l IN split($data, '\n')| toInteger(split(l,',')[1])]
LET col_ixes = [l IN split($data, '\n')| toInteger(split(l,',')[0])]
UNWIND row_ixes AS row_ix
UNWIND col_ixes AS col_ix
CALL (row_ix, col_ix) {
  MERGE (t:Tile {row_ix: row_ix, col_ix: col_ix})
  SET t.X = t.col_ix, t.Y=-t.row_ix // optional Cartesian coordinates for visualisation
} IN TRANSACTIONS OF 1000 ROWS
RETURN count(*) AS _

NEXT

// Step 2: Tag the actual red tiles and give them a stable order (red_id)
LET red_coords = [l IN split($data, '\n')| {row_ix: toInteger(split(l,',')[1]), col_ix: toInteger(split(l,',')[0])} ]
UNWIND range (0, size(red_coords)-1) AS ix
WITH red_coords[ix] AS red_coord, ix
MATCH (t:Tile {row_ix: red_coord.row_ix, col_ix: red_coord.col_ix})
SET t:Red, t.red_id=ix;

MATCH (r1:Red), (r2:Red)
WITH r1, r2, (abs(r1.row_ix-r2.row_ix)+1) * (abs(r1.col_ix-r2.col_ix)+1) AS area
ORDER BY area DESC
RETURN area AS part1 LIMIT 1;

CYPHER 25

// Horizontal connections (east)
MATCH (t:Red)
WITH t, t.row_ix AS row, t.col_ix AS col
ORDER BY row
WITH col, collect(t) AS column
CALL(column) {
  UNWIND range (0, size(column)-2) AS ix
  WITH column[ix] AS red_tile1, column[ix + 1] AS red_tile2
  WHERE abs(red_tile1.red_id - red_tile2.red_id) IN [1, count{MATCH (r:Red) RETURN r}-1]
  MERGE (red_tile1)-[:NEXT_RED_SOUTH]->(red_tile2)
}
RETURN count(column) AS _

NEXT

// Vertical connections (south)
MATCH (t:Red)
WITH t, t.row_ix AS row, t.col_ix AS col
ORDER BY col
WITH row, collect(t) AS row_tiles
CALL(row_tiles) {
  UNWIND range (0, size(row_tiles)-2) AS ix
  WITH row_tiles[ix] AS red_tile1, row_tiles[ix + 1] AS red_tile2
  WHERE abs(red_tile1.red_id - red_tile2.red_id) IN [1, count{MATCH (r:Red) RETURN r}-1]
  MERGE (red_tile1)-[:NEXT_RED_EAST]->(red_tile2)
}
RETURN count(row_tiles) AS _;

CYPHER 25

// Horizontal border segments
MATCH (r1:Red)-[r:NEXT_RED_EAST]->(r2:Red)
MATCH (t:Tile)
WHERE t.row_ix = r1.row_ix AND r1.col_ix <= t.col_ix <= r2.col_ix
WITH r, t ORDER BY t.col_ix
WITH r, collect(t) AS ts
CALL (ts) {
  UNWIND range(0, size(ts)-2) AS ix
  WITH ts[ix] AS t1, ts[ix+1] AS t2 
  MERGE (t1)-[:NEXT_BORDER_EAST]->(t2)
}
RETURN count(*) AS _

NEXT

// Vertical border segments
MATCH (r1:Red)-[r:NEXT_RED_SOUTH]->(r2:Red)
MATCH (t:Tile)
WHERE t.col_ix = r1.col_ix AND r1.row_ix <= t.row_ix <= r2.row_ix
WITH r, t ORDER BY t.row_ix
WITH r, collect(t) AS ts
CALL (ts) {
  UNWIND range(0, size(ts)-2) AS ix
  WITH ts[ix] AS t1, ts[ix+1] AS t2 
  MERGE (t1)-[:NEXT_BORDER_SOUTH]->(t2)
}
RETURN count(*) AS _;

// :Awesome → these are the points where a left-to-right ray crosses the polygon boundary
// (Relate port: a horizontal border run always goes from one red corner to the next, so the
//  original -[:NEXT_BORDER_EAST]->* walk is one :NEXT_RED_EAST hop. Same 564 tiles, and no
//  250-hop recursion, which overflows the browser's WebAssembly stack.)
CALL () {
  MATCH ()-[:NEXT_BORDER_SOUTH]->(t:Tile)-[:NEXT_BORDER_SOUTH]->()
  RETURN t

  UNION

  MATCH ()-[:NEXT_BORDER_SOUTH]->(t:Red)-[:NEXT_RED_EAST]->(:Red)-[:NEXT_BORDER_SOUTH]->()
  RETURN t

  UNION

  MATCH ()<-[:NEXT_BORDER_SOUTH]-(t:Red)-[:NEXT_RED_EAST]->(:Red)<-[:NEXT_BORDER_SOUTH]-()
  RETURN t
}
SET t:Awesome;

// :Lonely = tiles that currently have NO border relationship at all
// (they are not decided yet – they can become inside, outside, or even border later)
MATCH (t:Tile)
WHERE NOT EXISTS {(t)-[:NEXT_BORDER_EAST|NEXT_BORDER_SOUTH]-()}
SET t:Lonely;

// Classic point-in-polygon even-odd rule implemented purely in Cypher
// Every time we cross an :Awesome tile we toggle inside/outside
CYPHER 25
MATCH (t:Awesome|Lonely)
WITH t, t.row_ix AS row_ix
ORDER BY t.col_ix
WITH row_ix, collect(t) AS awesomelonely_row
CALL (awesomelonely_row) {
  UNWIND range(0, size(awesomelonely_row)-1) AS ix
  WITH
    awesomelonely_row[ix] AS l,
    ix,
    size([x IN awesomelonely_row[0..ix] WHERE x:Awesome])%2 = 1 AS inside
  CALL (l, inside){
    WHEN l:Lonely AND inside THEN {
      SET l:Inside
    }
  }
};

CYPHER 25
// vertical connections
MATCH (t:Tile)
WITH t, t.row_ix AS row, t.col_ix AS col
ORDER BY row
WITH col, collect(t) AS column
CALL(column) {
  UNWIND range (0, size(column)-2) AS ix
  WITH column[ix] AS tile1, column[ix + 1] AS tile2
  WHERE (NOT tile1:Lonely OR tile1:Inside)
    AND (NOT tile2:Lonely OR tile2:Inside)
  MERGE (tile1)-[:NEXT_SOUTH]->(tile2)
}
RETURN count(column) AS _

NEXT

// horizontal connections
MATCH (t:Tile)
WITH t, t.row_ix AS row, t.col_ix AS col
ORDER BY col
WITH row, collect(t) AS row_tiles
CALL(row_tiles) {
  UNWIND range (0, size(row_tiles)-2) AS ix
  WITH row_tiles[ix] AS tile1, row_tiles[ix + 1] AS tile2
  WHERE (NOT tile1:Lonely OR tile1:Inside)
    AND (NOT tile2:Lonely OR tile2:Inside)
  MERGE (tile1)-[:NEXT_EAST]->(tile2)
}
RETURN count(row_tiles) AS _;

CYPHER 25

// Part 2 – the largest rectangle whose four sides run through allowed tiles only.
//
// Original (Neo4j) version, kept for reference:
//   MATCH (a:Red), (c:Red)
//   WITH a, c, (abs(c.col_ix-a.col_ix)+1)*(abs(c.row_ix-a.row_ix)+1) AS area
//   ORDER BY area DESC
//   RETURN a, c, area
//   NEXT
//   MATCH path=(a:Red)-[:NEXT_EAST]->*(b:Tile {col_ix: c.col_ix, row_ix: a.row_ix})
//     -[:NEXT_SOUTH]-*(c:Red)<-[:NEXT_EAST]-*(d:Tile {col_ix: a.col_ix, row_ix: c.row_ix})-[:NEXT_SOUTH]-*(a)
//   RETURN area AS part2
//   LIMIT 1
//
// Relate port: on real inputs the four ->* walks are ~250 hops long, which overflows the
// browser's WebAssembly stack, and NEXT carries the 246k (a, c) rows as one value over the
// 256 MB limit. Same test without recursion: every allowed tile learns how far its run of
// NEXT_EAST / NEXT_SOUTH links reaches, then each side is a comparison.
MATCH (t:Tile)
SET t.e = EXISTS {(t)-[:NEXT_EAST]->()}, t.s = EXISTS {(t)-[:NEXT_SOUTH]->()};

CYPHER 25
// east_end: last column reachable eastwards (scan each row from the east)
MATCH (t:Tile)
WITH t ORDER BY t.col_ix DESC
WITH t.row_ix AS row, collect(t) AS ts
CALL (ts) {
  LET ends = reduce(acc = [], t IN ts | acc + [CASE WHEN t.e THEN acc[-1] ELSE t.col_ix END])
  UNWIND range(0, size(ts)-1) AS ix
  WITH ts[ix] AS t, ends[ix] AS e
  SET t.east_end = e
}
RETURN count(*) AS _

NEXT

// south_end: last row reachable southwards (scan each column from the south)
MATCH (t:Tile)
WITH t ORDER BY t.row_ix DESC
WITH t.col_ix AS col, collect(t) AS ts
CALL (ts) {
  LET ends = reduce(acc = [], t IN ts | acc + [CASE WHEN t.s THEN acc[-1] ELSE t.row_ix END])
  UNWIND range(0, size(ts)-1) AS ix
  WITH ts[ix] AS t, ends[ix] AS e
  SET t.south_end = e
}
RETURN count(*) AS _;

// a = west corner, c = east corner, b / d = the two other corners
MATCH (a:Red), (c:Red) WHERE a.col_ix <= c.col_ix
MATCH (b:Tile {row_ix: a.row_ix, col_ix: c.col_ix}), (d:Tile {row_ix: c.row_ix, col_ix: a.col_ix})
WHERE a.east_end >= c.col_ix AND d.east_end >= c.col_ix
  AND CASE WHEN a.row_ix <= c.row_ix
        THEN a.south_end >= c.row_ix AND b.south_end >= c.row_ix
        ELSE d.south_end >= a.row_ix AND c.south_end >= a.row_ix END
RETURN max((c.col_ix - a.col_ix + 1) * (abs(c.row_ix - a.row_ix) + 1)) AS part2;
