// Advent of Code 2019 - Day 3: Crossed Wires
// https://adventofcode.com/2019/day/3
// Each wire becomes a list of segments [x1, y1, x2, y2, steps before the segment] (a reduce over its moves).
// Every horizontal segment of one wire is crossed with every vertical segment of the other: the crossing point
// lies in both bounding boxes. Steps to a crossing = steps before each segment + distance inside it; the minimum
// over all segment pairs is the first-visit value the puzzle asks for.

CYPHER 25
LET wires = [l IN split(trim($data), '\n') |
  reduce(acc = {x: 0, y: 0, n: 0, segs: []}, t IN split(trim(l), ',') |
    head([m IN [[CASE left(t, 1) WHEN 'R' THEN 1 WHEN 'L' THEN -1 ELSE 0 END,
                 CASE left(t, 1) WHEN 'U' THEN 1 WHEN 'D' THEN -1 ELSE 0 END, toInteger(substring(t, 1))]] |
      {x: acc.x + m[0] * m[2], y: acc.y + m[1] * m[2], n: acc.n + m[2],
       segs: acc.segs + [[acc.x, acc.y, acc.x + m[0] * m[2], acc.y + m[1] * m[2], acc.n]]}])).segs]
UNWIND wires[0] AS a
UNWIND wires[1] AS b
WITH a, b WHERE (a[1] = a[3]) <> (b[1] = b[3])
WITH a, b, CASE WHEN a[1] = a[3] THEN b[0] ELSE a[0] END AS px, CASE WHEN a[1] = a[3] THEN a[1] ELSE b[1] END AS py
WHERE NOT (px = 0 AND py = 0)
  AND (px - a[0]) * (px - a[2]) <= 0 AND (py - a[1]) * (py - a[3]) <= 0
  AND (px - b[0]) * (px - b[2]) <= 0 AND (py - b[1]) * (py - b[3]) <= 0
RETURN min(abs(px) + abs(py)) AS part1,
       min(a[4] + abs(px - a[0]) + abs(py - a[1]) + b[4] + abs(px - b[0]) + abs(py - b[1])) AS part2;
