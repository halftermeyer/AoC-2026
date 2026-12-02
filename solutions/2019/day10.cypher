// Advent of Code 2019 - Day 10: Monitoring Station
// https://adventofcode.com/2019/day/10
// From each asteroid, every other one is seen along its reduced direction (dx, dy divided by their gcd, a short
// Euclid reduce). Part 1: the asteroid with the most distinct directions. Part 2: the laser sweeps clockwise from
// up, one asteroid per direction per turn, so the k-th nearest asteroid on a direction falls in turn k; the
// vaporization order is (turn, clockwise angle), and the 200th gives x * 100 + y.
// Example: the page's 20 x 20 map (210 from 11,13; the 200th vaporized is 8,2).

CYPHER 25
LET lines = [l IN split(trim($data), '\n') | trim(l)]
LET rocks = [y IN range(0, size(lines) - 1) | [x IN range(0, size(lines[y]) - 1) WHERE substring(lines[y], x, 1) = '#' | [x, y]]]
UNWIND coll.flatten(rocks) AS a
UNWIND coll.flatten(rocks) AS b
WITH a, b WHERE a <> b
WITH a, b, b[0] - a[0] AS dx, b[1] - a[1] AS dy
WITH a, b, dx, dy, reduce(p = [abs(dx), abs(dy)], _ IN range(1, 40) | CASE WHEN p[1] = 0 THEN p ELSE [p[1], p[0] % p[1]] END)[0] AS g
WITH a, collect({b: b, dir: [dx / g, dy / g], dist: abs(dx) + abs(dy)}) AS seen
WITH a, seen, size(coll.distinct([s IN seen | s.dir])) AS visible
ORDER BY visible DESC LIMIT 1
UNWIND seen AS s
WITH visible, s ORDER BY s.dist
WITH visible, s.dir AS dir, collect(s.b) AS line
UNWIND range(0, size(line) - 1) AS turn
WITH visible, turn, line[turn] AS b, (atan2(dir[0], -dir[1]) + 2 * pi()) % (2 * pi()) AS angle
ORDER BY turn, angle
WITH visible, collect(b) AS order
RETURN visible AS part1, order[199][0] * 100 + order[199][1] AS part2;
