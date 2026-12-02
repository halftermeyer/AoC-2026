// Advent of Code 2021 - Day 5: Hydrothermal Venture  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/5
// Rewrite (2025 style): the original builds the grid, links neighbour cells and walks NEXT_TO* / ABOVE* /
// DIAG_NEXT* / ANTIDIAG_NEXT* from each line start to its end. On Relate the full grid passes 1.5 GB and the
// long var-length walks overflow the WASM stack, so each line is expanded into its points with range() and
// the overlaps are counted by grouping on the point (no graph).

// part 1: horizontal and vertical lines only
CYPHER 25
UNWIND split($data, '\n') AS line
WITH [p IN split(line, ' -> ') | [v IN split(p, ',') | toInteger(v)]] AS pts
WHERE size(pts) = 2 AND (pts[0][0] = pts[1][0] OR pts[0][1] = pts[1][1])
WITH pts, sign(pts[1][0] - pts[0][0]) AS dx, sign(pts[1][1] - pts[0][1]) AS dy,
     coll.max([abs(pts[1][0] - pts[0][0]), abs(pts[1][1] - pts[0][1])]) AS len
UNWIND range(0, len) AS i
WITH (pts[0][0] + i * dx) * 10000 + pts[0][1] + i * dy AS point, count(*) AS lines
WHERE lines > 1
RETURN count(*) AS part1;

// part 2: diagonal lines too
CYPHER 25
UNWIND split($data, '\n') AS line
WITH [p IN split(line, ' -> ') | [v IN split(p, ',') | toInteger(v)]] AS pts
WHERE size(pts) = 2
WITH pts, sign(pts[1][0] - pts[0][0]) AS dx, sign(pts[1][1] - pts[0][1]) AS dy,
     coll.max([abs(pts[1][0] - pts[0][0]), abs(pts[1][1] - pts[0][1])]) AS len
UNWIND range(0, len) AS i
WITH (pts[0][0] + i * dx) * 10000 + pts[0][1] + i * dy AS point, count(*) AS lines
WHERE lines > 1
RETURN count(*) AS part2;
