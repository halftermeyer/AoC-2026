// Advent of Code 2026 - Day 6: Obscured Airfield (graph variant)
// https://adventofcode.com/2026/day/6
// $data = puzzle input. Statements end with ';' at end of line.
// Lights are (:Light {id}) nodes and wires are [:WIRE] relationships. The corners are the lights with 2 wires, and the
// middle is the light whose shortest path to every corner has length side - 1.
// @params {anchors: [[1, 47, 30], [2, 29, 59], [3, 56, 35]], target: 2026}
// @example-params {anchors: [[1, 11, 20], [2, 10, 22], [3, 12, 20]], target: 7}

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
UNWIND split(split(line, '-')[1], ',') + [split(line, '-')[0]] AS id
WITH DISTINCT toInteger(id) AS id
CREATE (:Light {id: id});

CYPHER 25
CREATE INDEX light_id IF NOT EXISTS FOR (l:Light) ON (l.id);

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
UNWIND split(split(line, '-')[1], ',') AS b
MATCH (x:Light {id: toInteger(split(line, '-')[0])}), (y:Light {id: toInteger(b)})
MERGE (x)-[:WIRE]-(y);

// part 1
CYPHER 25
MATCH (l:Light)
WITH count(l) AS n, toInteger(round(sqrt(count(l)))) AS side
MATCH (corner:Light) WHERE COUNT { (corner)-[:WIRE]-() } = 2
MATCH p = SHORTEST 1 (corner)-[:WIRE]-{0,80}(x:Light)
WITH side, x, collect(length(p)) AS d
WHERE size(d) = 4 AND all(k IN d WHERE k = side - 1)
RETURN x.id AS part1;

// part 2: two corners A and B on one side (shortest path side - 1) give every light its local row and column
// (dA = r + c, dB = r + side - 1 - c), stored on the node; then the orientation (one of 8) and the translation that put
// lights 1, 2, 3 at their coordinates place the target light.
CYPHER 25
MATCH (l:Light)
WITH toInteger(round(sqrt(count(l)))) AS side
MATCH (a:Light) WHERE COUNT { (a)-[:WIRE]-() } = 2
WITH side, a ORDER BY a.id LIMIT 1
MATCH (b:Light) WHERE COUNT { (b)-[:WIRE]-() } = 2
MATCH p = SHORTEST 1 (a)-[:WIRE]-{1,80}(b)
WITH side, a, b WHERE length(p) = side - 1
WITH side, a, b ORDER BY b.id LIMIT 1
MATCH pa = SHORTEST 1 (a)-[:WIRE]-{0,80}(x:Light)
MATCH pb = SHORTEST 1 (b)-[:WIRE]-{0,80}(x)
SET x.r = (length(pa) + length(pb) - side + 1) / 2, x.c = (length(pa) - length(pb) + side - 1) / 2;

CYPHER 25
UNWIND [[0, 1, 1], [0, 1, -1], [0, -1, 1], [0, -1, -1], [1, 1, 1], [1, 1, -1], [1, -1, 1], [1, -1, -1]] AS t
MATCH (first:Light {id: $anchors[0][0]}), (target:Light {id: $target})
WITH t, target, [first.r, first.c] AS f
WITH t, target, [$anchors[0][1] - t[1] * f[t[0]], $anchors[0][2] - t[2] * f[1 - t[0]]] AS shift
WHERE all(k IN $anchors WHERE
  COUNT { MATCH (l:Light {id: k[0]})
          WHERE t[1] * [l.r, l.c][t[0]] + shift[0] = k[1] AND t[2] * [l.r, l.c][1 - t[0]] + shift[1] = k[2] } = 1)
RETURN toString(t[1] * [target.r, target.c][t[0]] + shift[0]) + ','
     + toString(t[2] * [target.r, target.c][1 - t[0]] + shift[1]) AS part2;
