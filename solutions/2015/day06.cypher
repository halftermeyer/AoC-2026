// Advent of Code 2015 - Day 6: Probably a Fire Hazard
// https://adventofcode.com/2015/day/6
// Coordinate compression instead of a million lights: the y edges of all rectangles cut the grid into horizontal
// strips; in a strip, only the rectangles covering it matter, and their x edges cut it into segments of identical
// lights. Each segment replays the instructions that cover it, in order, with one integer as state:
// 2 * brightness + on. A strip is one row, so the work is ~ strips x segments x instructions per strip.
// Example 1: the three part 1 instructions of the page; example 2: the two part 2 ones.

CYPHER 25
LET ins = [l IN split($data, '\n') WHERE trim(l) <> '' |
  head([w IN [split(replace(replace(trim(l), 'turn ', ''), ' through ', ','), ' ')] |
    head([c IN [[x IN split(w[1], ',') | toInteger(x)]] |
      {op: CASE w[0] WHEN 'on' THEN 0 WHEN 'off' THEN 1 ELSE 2 END,
       x1: c[0], y1: c[1], x2: c[2] + 1, y2: c[3] + 1}])])]
LET ys = coll.sort(coll.distinct([0, 1000] + [i IN ins | i.y1] + [i IN ins | i.y2]))
UNWIND range(0, size(ys) - 2) AS k
LET y = ys[k]
LET active = [i IN ins WHERE i.y1 <= y < i.y2]
LET xs = coll.sort(coll.distinct([0, 1000] + [i IN active | i.x1] + [i IN active | i.x2]))
LET segs = [j IN range(0, size(xs) - 2) |
  head([x IN [xs[j]] |
    [xs[j + 1] - x,
     reduce(s = 0, i IN active |
       CASE WHEN i.x1 <= x < i.x2 THEN
         CASE i.op
           WHEN 0 THEN (s / 2 + 1) * 2 + 1
           WHEN 1 THEN CASE WHEN s / 2 > 0 THEN (s / 2 - 1) * 2 ELSE 0 END
           ELSE (s / 2 + 2) * 2 + 1 - s % 2
         END
       ELSE s END)]])]
RETURN sum((ys[k + 1] - y) * reduce(t = 0, sg IN segs | t + sg[0] * (sg[1] % 2))) AS part1,
       sum((ys[k + 1] - y) * reduce(t = 0, sg IN segs | t + sg[0] * (sg[1] / 2))) AS part2;
