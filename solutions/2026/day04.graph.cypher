// Advent of Code 2026 - Day 4: Perilous Pier (graph variant)
// https://adventofcode.com/2026/day/4
// $data = puzzle input. Statements end with ';' at end of line.
// Two known colors that differ, d positions apart, CLASH: a period p that divides d would print both from the same
// instruction. So a barcode's cost is the smallest p that divides none of its clash distances.

CYPHER 25
LET barcodes = [l IN split($data, '\n') WHERE l <> '']
UNWIND range(0, size(barcodes) - 1) AS n
WITH n, split(barcodes[n], '') AS s
CREATE (b:Barcode {n: n, length: size(s)})
WITH b, s
UNWIND [i IN range(0, size(s) - 1) WHERE s[i] <> '?'] AS i
CREATE (b)-[:HAS]->(:Color {i: i, color: s[i]});

CYPHER 25
MATCH (b:Barcode)-[:HAS]->(x:Color), (b)-[:HAS]->(y:Color)
WHERE x.i < y.i AND x.color <> y.color
CREATE (x)-[:CLASH {d: y.i - x.i}]->(y);

// part 1
CYPHER 25
MATCH (b:Barcode)
RETURN sum(head([p IN range(1, b.length)
  WHERE NOT EXISTS { (b)-[:HAS]->(:Color)-[c:CLASH]->(:Color) WHERE c.d % p = 0 }])) AS part1;

// part 2: the lines are one barcode. Its known colors become (:Spot) nodes, and a fixed-point loop tries one period
// per round: p works when every slot (i % p) holds a single color. The round that finds it divides by zero, which
// stops the loop and rolls that round back, so the search node keeps the last period that failed.
CYPHER 25
LET s = split(replace($data, '\n', ''), '')
UNWIND [j IN range(0, size(s) - 1) WHERE s[j] <> '?'] AS j
CREATE (:Spot {i: j, color: s[j]});

CYPHER 25
CREATE (:Search {failed: 0});

CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  MATCH (search:Search)
  WITH search, search.failed + 1 AS p
  CALL (p) {
    MATCH (x:Spot)
    WITH x.i % p AS slot, count(DISTINCT x.color) AS colors
    RETURN max(colors) AS worst
  }
  WITH search, p, CASE WHEN worst <= 1 THEN 1 / 0 ELSE 0 END AS go
  SET search.failed = p
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
MATCH (search:Search)
RETURN search.failed + 1 AS part2;
