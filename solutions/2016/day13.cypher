// Advent of Code 2016 - Day 13: A Maze of Twisty Little Cubicles
// https://adventofcode.com/2016/day/13
// The maze is generated on an n x n window (1 bits counted with powers of two, no bitwise operators), then a BFS
// sweeps a list of distances indexed by cell (y * n + x) once per layer.
// @params {tx: 31, ty: 39, n: 80}
// @example-params {tx: 7, ty: 4, n: 40}

CYPHER 25
LET fav = toInteger(trim($data))
LET n = $n
LET pw = [k IN range(0, 24) | toInteger(2 ^ k)]
LET open = [c IN range(0, n * n - 1) | head([v IN [(c % n) * (c % n) + 3 * (c % n) + 2 * (c % n) * (c / n) + c / n + (c / n) * (c / n) + fav] |
  reduce(b = 0, p IN pw | b + (v / p) % 2) % 2 = 0])]
LET target = $ty * n + $tx
LET res = reduce(st = [[c IN range(0, n * n - 1) | CASE WHEN c = n + 1 THEN 0 ELSE -1 END], 0, false], _ IN range(1, 400) |
  CASE WHEN st[2] THEN st ELSE head([d IN [st[0]] | head([nd IN [[c IN range(0, n * n - 1) | CASE
      WHEN d[c] >= 0 THEN d[c]
      WHEN open[c] AND ((c % n > 0 AND d[c - 1] = st[1]) OR (c % n < n - 1 AND d[c + 1] = st[1])
        OR (c >= n AND d[c - n] = st[1]) OR (c < n * n - n AND d[c + n] = st[1])) THEN st[1] + 1
      ELSE -1 END]] |
    [nd, st[1] + 1, (nd[target] >= 0 AND st[1] >= 50) OR nd = d]])]) END)

RETURN res[0][target] AS part1, size([x IN res[0] WHERE x >= 0 AND x <= 50]) AS part2;
