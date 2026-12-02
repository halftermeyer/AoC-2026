// Advent of Code 2024 - Day 6: Guard Gallivant
// https://adventofcode.com/2024/day/6
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: the guard moves by whole straight runs. A state is one integer key = cell * 4 + direction
// (cell = y * W + x, direction 0 up, 1 right, 2 down, 3 left). One jump looks up the nearest obstacle in the
// state's row or column (obstacle lists per row and per column) and lands just before it, turned right; -1 = out.
// Part 1 expands the jumps into the cells they cross. Part 2 tries an obstacle on each visited cell (except the
// start): obstacle lists rebuilt with it, jumps until out or until a state repeats (Brent's cycle detection:
// compare to the state saved at the last power-of-two step), in chunks of 50 jumps so finished runs cost little.

// part 1
CYPHER 25
LET g = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), '')]
LET H = size(g)
LET W = size(g[0])
LET R = [y IN range(0, H - 1) | [x IN range(0, W - 1) WHERE g[y][x] = '#']]
LET C = [x IN range(0, W - 1) | [y IN range(0, H - 1) WHERE g[y][x] = '#']]
LET start = head([p IN range(0, H * W - 1) WHERE g[p / W][p % W] = '^'])
LET path = reduce(s = [start * 4], i IN range(1, 10000) | CASE WHEN s[-1] < 0 THEN s ELSE s +
  head([y IN [s[-1] / 4 / W] | head([x IN [s[-1] / 4 % W] | coalesce(CASE s[-1] % 4
    WHEN 0 THEN ((coll.max([v IN C[x] WHERE v < y]) + 1) * W + x) * 4 + 1
    WHEN 1 THEN (y * W + coll.min([v IN R[y] WHERE v > x]) - 1) * 4 + 2
    WHEN 2 THEN ((coll.min([v IN C[x] WHERE v > y]) - 1) * W + x) * 4 + 3
    ELSE (y * W + coll.max([v IN R[y] WHERE v < x]) + 1) * 4 END, -1)])]) END)
LET last = path[-2]
LET y = last / 4 / W
LET x = last / 4 % W
LET points = [k IN path[..-1] | k / 4] +
  [CASE last % 4 WHEN 0 THEN x WHEN 1 THEN y * W + W - 1 WHEN 2 THEN (H - 1) * W + x ELSE y * W END]
LET cells = coll.flatten([i IN range(0, size(points) - 2) |
  range(coll.min([points[i], points[i + 1]]), coll.max([points[i], points[i + 1]]),
        CASE WHEN points[i] / W = points[i + 1] / W THEN 1 ELSE W END)])
RETURN size(coll.distinct(cells)) AS part1;

// part 2
CYPHER 25
LET g = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), '')]
LET H = size(g)
LET W = size(g[0])
LET R0 = [y IN range(0, H - 1) | [x IN range(0, W - 1) WHERE g[y][x] = '#']]
LET C0 = [x IN range(0, W - 1) | [y IN range(0, H - 1) WHERE g[y][x] = '#']]
LET start = head([p IN range(0, H * W - 1) WHERE g[p / W][p % W] = '^'])
LET path = reduce(s = [start * 4], i IN range(1, 10000) | CASE WHEN s[-1] < 0 THEN s ELSE s +
  head([y IN [s[-1] / 4 / W] | head([x IN [s[-1] / 4 % W] | coalesce(CASE s[-1] % 4
    WHEN 0 THEN ((coll.max([v IN C0[x] WHERE v < y]) + 1) * W + x) * 4 + 1
    WHEN 1 THEN (y * W + coll.min([v IN R0[y] WHERE v > x]) - 1) * 4 + 2
    WHEN 2 THEN ((coll.min([v IN C0[x] WHERE v > y]) - 1) * W + x) * 4 + 3
    ELSE (y * W + coll.max([v IN R0[y] WHERE v < x]) + 1) * 4 END, -1)])]) END)
LET last = path[-2]
LET y = last / 4 / W
LET x = last / 4 % W
LET points = [k IN path[..-1] | k / 4] +
  [CASE last % 4 WHEN 0 THEN x WHEN 1 THEN y * W + W - 1 WHEN 2 THEN (H - 1) * W + x ELSE y * W END]
LET cells = coll.flatten([i IN range(0, size(points) - 2) |
  range(coll.min([points[i], points[i + 1]]), coll.max([points[i], points[i + 1]]),
        CASE WHEN points[i] / W = points[i + 1] / W THEN 1 ELSE W END)])
UNWIND [c IN coll.distinct(cells) WHERE c <> start] AS o
LET R = [i IN range(0, H - 1) | CASE WHEN i = o / W THEN R0[i] + [o % W] ELSE R0[i] END]
LET C = [i IN range(0, W - 1) | CASE WHEN i = o % W THEN C0[i] + [o / W] ELSE C0[i] END]
// s = [key, status (0 running, 1 out, 2 loop), jumps, saved key, next power of two]
LET fin = reduce(s = [start * 4, 0, 0, start * 4, 1], i IN range(1, 100) | CASE WHEN s[1] <> 0 THEN s ELSE
  reduce(t = s, j IN range(1, 50) | CASE WHEN t[1] <> 0 THEN t ELSE
    head([nk IN [head([y IN [t[0] / 4 / W] | head([x IN [t[0] / 4 % W] | coalesce(CASE t[0] % 4
      WHEN 0 THEN ((coll.max([v IN C[x] WHERE v < y]) + 1) * W + x) * 4 + 1
      WHEN 1 THEN (y * W + coll.min([v IN R[y] WHERE v > x]) - 1) * 4 + 2
      WHEN 2 THEN ((coll.min([v IN C[x] WHERE v > y]) - 1) * W + x) * 4 + 3
      ELSE (y * W + coll.max([v IN R[y] WHERE v < x]) + 1) * 4 END, -1)])])] |
      CASE WHEN nk < 0 THEN [t[0], 1, t[2], t[3], t[4]]
           WHEN nk = t[3] THEN [nk, 2, t[2] + 1, t[3], t[4]]
           WHEN t[2] + 1 = t[4] THEN [nk, 0, t[2] + 1, nk, t[4] * 2]
           ELSE [nk, 0, t[2] + 1, t[3], t[4]] END]) END) END)
WITH collect(fin[1]) AS st
RETURN size([s IN st WHERE s = 2]) AS part2, size([s IN st WHERE s = 0]) AS unfinished;
