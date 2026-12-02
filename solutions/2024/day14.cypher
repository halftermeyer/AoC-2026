// Advent of Code 2024 - Day 14: Restroom Redoubt
// https://adventofcode.com/2024/day/14
// $data = puzzle input. Statements end with ';' at end of line.
// @params {w: 101, h: 103}
// @example-params {w: 11, h: 7}
// No graph. Part 1: positions after 100 s with ((p + 100 v) % n + n) % n, robots counted per quadrant.
// Part 2 heuristic: the tree is the moment the robots bunch up. The x coordinates repeat every w seconds and the
// y coordinates every h seconds, so take tx in 0..w-1 with the lowest variance of x, ty in 0..h-1 with the lowest
// variance of y, and combine them with the Chinese remainder theorem (t = tx mod w, t = ty mod h; w, h coprime).
// (The example has no tree: its part 2 value means nothing.)

CYPHER 25
LET R = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [t IN split(replace(replace(replace(trim(l), 'p=', ''), ' v=', ','), ' ', ''), ',') | toInteger(t)]]
LET w = $w
LET h = $h
LET pos = [r IN R | [((r[0] + 100 * r[2]) % w + w) % w, ((r[1] + 100 * r[3]) % h + h) % h]]
LET q = [k IN [[0, 0], [1, 0], [0, 1], [1, 1]] | size([p IN pos WHERE p[0] <> w / 2 AND p[1] <> h / 2
                                                    AND (p[0] > w / 2) = (k[0] = 1) AND (p[1] > h / 2) = (k[1] = 1)])]
LET n = size(R)
LET vx = [t IN range(0, w - 1) | head([xs IN [[r IN R | ((r[0] + t * r[2]) % w + w) % w]] |
  n * reduce(a = 0, x IN xs | a + x * x) - reduce(a = 0, x IN xs | a + x) ^ 2])]
LET vy = [t IN range(0, h - 1) | head([ys IN [[r IN R | ((r[1] + t * r[3]) % h + h) % h]] |
  n * reduce(a = 0, y IN ys | a + y * y) - reduce(a = 0, y IN ys | a + y) ^ 2])]
LET tx = head([t IN range(0, w - 1) WHERE vx[t] = coll.min(vx)])
LET ty = head([t IN range(0, h - 1) WHERE vy[t] = coll.min(vy)])
RETURN q[0] * q[1] * q[2] * q[3] AS part1,
       head([k IN range(0, h - 1) WHERE (tx + w * k) % h = ty | tx + w * k]) AS part2;
