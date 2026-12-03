// Advent of Code 2026 - Day 3: Foggy Forest (graph-pattern alternative)
// https://adventofcode.com/2026/day/3
// $data = puzzle input. Statements end with ';' at end of line.
// Trees are nodes; trees in the same row are linked by [:H {k}] (k = distance), trees in the same column by
// [:V {k}]. A square is then a 4-cycle whose four edges have the same k. The edges are written row by row and
// column by column in batches (CALL IN TRANSACTIONS), ready for a bigger part 2.

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE l <> '']
UNWIND range(0, size(rows) - 1) AS r
UNWIND [c IN range(0, size(rows[r]) - 1) WHERE substring(rows[r], c, 1) = '#'] AS c
CREATE (:Tree {r: r, c: c, id: r * 1000 + c});

CYPHER 25
CREATE INDEX tree_id IF NOT EXISTS FOR (t:Tree) ON (t.id);

// [:H {k}] between every two trees of a row, [:V {k}] between every two trees of a column
CYPHER 25
MATCH (t:Tree)
WITH t.r AS r, t ORDER BY t.c
WITH r, collect(t) AS ts
CALL (ts) {
  UNWIND range(0, size(ts) - 2) AS i
  UNWIND range(i + 1, size(ts) - 1) AS j
  WITH ts[i] AS a, ts[j] AS b
  CREATE (a)-[:H {k: b.c - a.c}]->(b)
} IN TRANSACTIONS OF 10 ROWS;

CYPHER 25
MATCH (t:Tree)
WITH t.c AS c, t ORDER BY t.r
WITH c, collect(t) AS ts
CALL (ts) {
  UNWIND range(0, size(ts) - 2) AS i
  UNWIND range(i + 1, size(ts) - 1) AS j
  WITH ts[i] AS a, ts[j] AS b
  CREATE (a)-[:V {k: b.r - a.r}]->(b)
} IN TRANSACTIONS OF 10 ROWS;

// part 1: a = top-left, b = top-right, c = bottom-left, d = bottom-right
CYPHER 25
MATCH (a:Tree)-[top:H]->(b:Tree)-[right:V]->(d:Tree)<-[bottom:H]-(c:Tree)<-[left:V]-(a)
WHERE right.k = top.k AND bottom.k = top.k AND left.k = top.k
RETURN count(*) AS part1;

// part 2: squares at any rotation. Corner a and edge vector v = (dr, dc) to b, with dc > 0 and dr >= 0 (exactly one
// edge of each square, going around it); the two other corners, b + w and a + w with w = (dc, -dr), are looked up
// by id. One CALL per tree keeps each pass to one row of pairs.
CYPHER 25
MATCH (a:Tree)
CALL (a) {
  MATCH (b:Tree) WHERE b.c > a.c AND b.r >= a.r
  WITH b, b.r - a.r AS dr, b.c - a.c AS dc
  MATCH (d:Tree {id: (b.r + dc) * 1000 + b.c - dr})
  MATCH (c:Tree {id: (a.r + dc) * 1000 + a.c - dr})
  WHERE d.c = b.c - dr AND c.c = a.c - dr  // ids only encode a column in 0..999
  RETURN count(*) AS squares
}
RETURN sum(squares) AS part2;
