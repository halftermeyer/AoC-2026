// Advent of Code 2021 - Day 25: Sea Cucumber
// https://adventofcode.com/2021/day/25
// The map is a list of row strings. The east herd moves with one string replace per row ('>.' -> '.>' replaces
// non-overlapping pairs left to right, which is exactly "move if the cell ahead was free"), plus the wrap-around
// from the last column to the first. The south herd does the same on the columns (transpose, replace 'v.' -> '.v',
// transpose back). The steps run in a reduce until a step changes nothing.
// Example: the 9 x 10 map of the puzzle (part 1 = 58). Part 2 is the free 50th star (no answer to compute).

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET H = size(rows)
LET W = size(rows[0])
RETURN reduce(s = [rows, 0, false], step IN range(1, 10000) |
  CASE WHEN s[2] THEN s ELSE
    [east IN [[r IN s[0] |
        [r2 IN [replace(r, '>.', '.>')] |
          CASE WHEN substring(r, W - 1, 1) = '>' AND substring(r, 0, 1) = '.' THEN '>' + substring(r2, 1, W - 2) + '.' ELSE r2 END][0]]] |
      [south IN [[j IN range(0, W - 1) |
          [c IN [reduce(t = '', r IN east | t + substring(r, j, 1))] |
            [c2 IN [replace(c, 'v.', '.v')] |
              CASE WHEN substring(c, H - 1, 1) = 'v' AND substring(c, 0, 1) = '.' THEN 'v' + substring(c2, 1, H - 2) + '.' ELSE c2 END][0]][0]]] |
        [nxt IN [[i IN range(0, H - 1) | reduce(t = '', c IN south | t + substring(c, i, 1))]] |
          [nxt, step, nxt = s[0]]][0]][0]][0]
  END)[1] AS part1;
