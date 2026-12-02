// Advent of Code 2015 - Day 18: Like a GIF For Your Yard
// https://adventofcode.com/2015/day/18
// The grid is one flat list of 0/1 with a border of dead cells (width n + 2), so the 8 neighbours of cell i are
// fixed offsets and each step is a single list comprehension. Part 2 forces the 4 corners on after every step.
// @example-params {steps: 4, steps2: 5}

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET n = size(rows)
LET w = n + 2
LET inside = [i IN range(0, w * w - 1) | i / w >= 1 AND i / w <= n AND i % w >= 1 AND i % w <= n]
LET g0 = [i IN range(0, w * w - 1) |
  CASE WHEN NOT inside[i] THEN 0 WHEN substring(rows[i / w - 1], i % w - 1, 1) = '#' THEN 1 ELSE 0 END]
LET offs = [-w - 1, -w, -w + 1, -1, 1, w - 1, w, w + 1]
LET corners = [w + 1, w + n, n * w + 1, n * w + n]
LET g1 = reduce(g = g0, step IN range(1, coalesce($steps, 100)) |
  [i IN range(0, w * w - 1) |
    CASE WHEN NOT inside[i] THEN 0 ELSE
      head([c IN [g[i + offs[0]] + g[i + offs[1]] + g[i + offs[2]] + g[i + offs[3]] +
                  g[i + offs[4]] + g[i + offs[5]] + g[i + offs[6]] + g[i + offs[7]]] |
        CASE WHEN c = 3 OR (c = 2 AND g[i] = 1) THEN 1 ELSE 0 END])
    END])
LET stuck0 = [i IN range(0, w * w - 1) | CASE WHEN i IN corners THEN 1 ELSE g0[i] END]
LET g2 = reduce(g = stuck0, step IN range(1, coalesce($steps2, 100)) |
  [i IN range(0, w * w - 1) |
    CASE WHEN NOT inside[i] THEN 0 WHEN i IN corners THEN 1 ELSE
      head([c IN [g[i + offs[0]] + g[i + offs[1]] + g[i + offs[2]] + g[i + offs[3]] +
                  g[i + offs[4]] + g[i + offs[5]] + g[i + offs[6]] + g[i + offs[7]]] |
        CASE WHEN c = 3 OR (c = 2 AND g[i] = 1) THEN 1 ELSE 0 END])
    END])
RETURN reduce(t = 0, x IN g1 | t + x) AS part1, reduce(t = 0, x IN g2 | t + x) AS part2;
