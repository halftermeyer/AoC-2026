// Advent of Code 2024 - Day 18: RAM Run
// https://adventofcode.com/2024/day/18
// $data = puzzle input. Statements end with ';' at end of line.
// @example-params {size: 7, fallen: 12}
// @params {size: 71, fallen: 1024}
// No graph: cell = y * size + x; T[cell] = index of the byte that falls on it (or a huge number). A BFS is a
// reduce over levels with state [previous level, current level, distance, found]: on a grid graph the
// neighbours of level L can only be in levels L - 1, L or L + 1, so "not visited" only checks the two small
// level lists. Cell c is open after bytes 0..j fell when T[c] > j. Part 2: binary search for the first byte
// index j that leaves no path (13 BFS probes).

// part 1
CYPHER 25
LET S = $size
LET B = [l IN split($data, '\n') WHERE trim(l) <> '' |
  toInteger(split(trim(l), ',')[1]) * $size + toInteger(split(trim(l), ',')[0])]
LET T = [c IN range(0, S * S - 1) | head([i IN [coll.indexOf(B, c)] | CASE WHEN i < 0 THEN 1000000000 ELSE i END])]
LET j = $fallen - 1
LET bfs = reduce(o = [[], [0], 0, false], chunk IN range(1, 60) | CASE WHEN o[3] OR size(o[1]) = 0 THEN o ELSE
  reduce(st = o, step IN range(1, 100) | CASE WHEN st[3] OR size(st[1]) = 0 THEN st ELSE
    head([nx IN [coll.distinct([n IN coll.flatten([c IN st[1] |
        [n IN [c - S, c + S, CASE WHEN c % S > 0 THEN c - 1 ELSE -1 END, CASE WHEN c % S < S - 1 THEN c + 1 ELSE -1 END]
         WHERE 0 <= n < S * S]])
      WHERE T[n] > j AND NOT n IN st[0] AND NOT n IN st[1]])] |
      [st[1], nx, st[2] + 1, (S * S - 1) IN nx]]) END) END)
RETURN CASE WHEN bfs[3] THEN bfs[2] END AS part1;

// part 2
CYPHER 25
LET S = $size
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET B = [l IN lines | toInteger(split(l, ',')[1]) * $size + toInteger(split(l, ',')[0])]
LET T = [c IN range(0, S * S - 1) | head([i IN [coll.indexOf(B, c)] | CASE WHEN i < 0 THEN 1000000000 ELSE i END])]
// [lo, hi]: bytes 0..lo-1 leave a path, bytes 0..hi block it
LET bs = reduce(lh = [$fallen, size(B) - 1], probe IN range(1, 20) | CASE WHEN lh[0] >= lh[1] THEN lh ELSE
  head([j IN [(lh[0] + lh[1]) / 2] |
    CASE WHEN reduce(o = [[], [0], 0, false], chunk IN range(1, 60) | CASE WHEN o[3] OR size(o[1]) = 0 THEN o ELSE
      reduce(st = o, step IN range(1, 100) | CASE WHEN st[3] OR size(st[1]) = 0 THEN st ELSE
        head([nx IN [coll.distinct([n IN coll.flatten([c IN st[1] |
            [n IN [c - S, c + S, CASE WHEN c % S > 0 THEN c - 1 ELSE -1 END, CASE WHEN c % S < S - 1 THEN c + 1 ELSE -1 END]
             WHERE 0 <= n < S * S]])
          WHERE T[n] > j AND NOT n IN st[0] AND NOT n IN st[1]])] |
          [st[1], nx, st[2] + 1, (S * S - 1) IN nx]]) END) END)[3]
    THEN [j + 1, lh[1]] ELSE [lh[0], j] END]) END)
RETURN lines[bs[0]] AS part2;
