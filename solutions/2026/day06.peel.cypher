// Advent of Code 2026 - Day 6, exploratory variant: peel the grid like an onion (part 1 only).
// https://adventofcode.com/2026/day/6
// $data = puzzle input. Statements end with ';' at end of line.
// Every round removes the lights with fewer than 4 live wires: the outer ring of the grid (corners have 2 wires, sides
// 3). The rings come off one by one, and the light left alone at the end is the middle one. (A k-core would not do:
// a finite grid has no 3-core, so every light has coreness 2; what matters here is the round a light comes off.)
// Part 2 needs coordinates, not rings: see day06.cypher.

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
UNWIND split(split(line, '-')[1], ',') + [split(line, '-')[0]] AS id
WITH DISTINCT toInteger(id) AS id
CREATE (:Light:Alive {id: id});

CYPHER 25
CREATE INDEX light_id IF NOT EXISTS FOR (l:Light) ON (l.id);

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
UNWIND split(split(line, '-')[1], ',') AS b
MATCH (x:Light {id: toInteger(split(line, '-')[0])}), (y:Light {id: toInteger(b)})
MERGE (x)-[:WIRE]-(y);

// one ring per round; the loop stops (1 / 0, rolled back) once a single light is alive.
// The ring is collected before anything is removed, so a round only ever sees the previous rounds' removals (a plain
// MATCH ... REMOVE gives the same rings on Relate 1.5.0 too; collecting first just makes the round explicit).
CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  WITH round, CASE WHEN COUNT { (:Alive) } <= 1 THEN 1 / 0 ELSE 0 END AS go
  MATCH (x:Alive) WHERE COUNT { (x)-[:WIRE]-(:Alive) } < 4
  WITH round, collect(x) AS ring
  FOREACH (x IN ring | SET x.ring = round REMOVE x:Alive)
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 1
CYPHER 25
MATCH (middle:Alive)
RETURN middle.id AS part1;
