// Advent of Code 2020 - Day 17: Conway Cubes
// https://adventofcode.com/2020/day/17
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 112, part 2 = 848.
// Active cubes are kept as integer keys x + 32y + 32^2 z + 32^3 w (coordinates shifted by 8, so a
// neighbour key is key + offset). Each cycle counts neighbours with UNWIND + aggregation: the cube
// itself contributes 100, each active neighbour 1, so the cube is active next if the sum is 3, 102 or 103.

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
CREATE (:Pocket {
  a3: coll.flatten([y IN range(0, size(rows) - 1) | [x IN range(0, size(rows[y]) - 1)
        WHERE substring(rows[y], x, 1) = '#' | (x + 8) + 32 * (y + 8) + 1024 * 8 + 32768 * 8]]),
  cycle: 0});

CYPHER 25
MATCH (p:Pocket) SET p.a4 = p.a3;

// six cycles, one per transaction
CYPHER 25
UNWIND range(1, 6) AS i
CALL (i) {
  MATCH (p:Pocket)
  CALL (p) {
    UNWIND p.a3 AS a
    UNWIND coll.flatten([dz IN range(-1, 1) | [dy IN range(-1, 1) | [dx IN range(-1, 1) |
             dx + 32 * dy + 1024 * dz]]], 2) AS o
    WITH a + o AS k, sum(CASE o WHEN 0 THEN 100 ELSE 1 END) AS s
    FILTER s IN [3, 102, 103]
    RETURN collect(k) AS n3
  }
  CALL (p) {
    UNWIND p.a4 AS a
    UNWIND coll.flatten([dw IN range(-1, 1) | [dz IN range(-1, 1) | [dy IN range(-1, 1) | [dx IN range(-1, 1) |
             dx + 32 * dy + 1024 * dz + 32768 * dw]]]], 3) AS o
    WITH a + o AS k, sum(CASE o WHEN 0 THEN 100 ELSE 1 END) AS s
    FILTER s IN [3, 102, 103]
    RETURN collect(k) AS n4
  }
  SET p.a3 = n3, p.a4 = n4, p.cycle = i
} IN TRANSACTIONS OF 1 ROW;

CYPHER 25
MATCH (p:Pocket)
RETURN size(p.a3) AS part1, size(p.a4) AS part2;
