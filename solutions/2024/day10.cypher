// Advent of Code 2024 - Day 10: Hoof It
// https://adventofcode.com/2024/day/10
// $data = puzzle input. Statements end with ';' at end of line.
// Graph: one (:Cell {id, h}) per grid cell and an [:UP] edge to each orthogonal neighbour exactly one higher.
// A hiking trail is a 9-hop [:UP] path from a height-0 cell: part 1 counts distinct (trailhead, summit) pairs,
// part 2 counts the paths.

CREATE INDEX cell_id IF NOT EXISTS FOR (c:Cell) ON (c.id);

CYPHER 25
LET g = [l IN split($data, '\n') WHERE trim(l) <> '' | [ch IN split(trim(l), '') | CASE ch WHEN '.' THEN -9 ELSE toInteger(ch) END]]
UNWIND range(0, size(g) - 1) AS y
UNWIND range(0, size(g[0]) - 1) AS x
CREATE (:Cell {id: y * 1000 + x, h: g[y][x]})
RETURN count(*) AS cells;

CYPHER 25
MATCH (a:Cell)
UNWIND [1, -1, 1000, -1000] AS dd
MATCH (b:Cell {id: a.id + dd})
WHERE b.h = a.h + 1
CREATE (a)-[:UP]->(b)
RETURN count(*) AS edges;

// part 1
CYPHER 25
MATCH (a:Cell {h: 0})-[:UP]->{9}(b:Cell)
RETURN count(DISTINCT [a.id, b.id]) AS part1;

// part 2
CYPHER 25
MATCH (a:Cell {h: 0})-[:UP]->{9}(b:Cell)
RETURN count(*) AS part2;
