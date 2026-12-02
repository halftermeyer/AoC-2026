// Advent of Code 2024 - Day 8: Resonant Collinearity
// https://adventofcode.com/2024/day/8
// $data = puzzle input. Statements end with ';' at end of line.
// Graph: one (:Antenna {f, y, x}) per antenna and a [:SAME_FREQ] edge for every ordered pair of antennas with
// the same frequency. An edge a -> b puts antinodes at b + k (b - a): k = 1 for part 1, every k >= 0 in the grid
// for part 2. Grid size kept on a (:Grid) node.

CYPHER 25
LET g = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), '')]
CREATE (:Grid {h: size(g), w: size(g[0])})
WITH g
UNWIND range(0, size(g) - 1) AS y
UNWIND range(0, size(g[0]) - 1) AS x
WITH g[y][x] AS f, y, x WHERE f <> '.'
CREATE (:Antenna {f: f, y: y, x: x})
RETURN count(*) AS antennas;

CYPHER 25
MATCH (a:Antenna), (b:Antenna) WHERE a.f = b.f AND a <> b
CREATE (a)-[:SAME_FREQ]->(b)
RETURN count(*) AS pairs;

// part 1
CYPHER 25
MATCH (gr:Grid)
MATCH (a:Antenna)-[:SAME_FREQ]->(b:Antenna)
WITH gr, 2 * b.y - a.y AS y, 2 * b.x - a.x AS x
WHERE 0 <= y < gr.h AND 0 <= x < gr.w
RETURN count(DISTINCT [y, x]) AS part1;

// part 2
CYPHER 25
MATCH (gr:Grid)
MATCH (a:Antenna)-[:SAME_FREQ]->(b:Antenna)
UNWIND range(0, coll.max([gr.h, gr.w])) AS k
WITH gr, b.y + k * (b.y - a.y) AS y, b.x + k * (b.x - a.x) AS x
WHERE 0 <= y < gr.h AND 0 <= x < gr.w
RETURN count(DISTINCT [y, x]) AS part2;
