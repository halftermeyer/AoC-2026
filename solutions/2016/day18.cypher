// Advent of Code 2016 - Day 18: Like a Rogue
// https://adventofcode.com/2016/day/18
// A tile is a trap iff its left and right neighbours differ (the four rules reduce to XOR): each row is a 0/1
// list padded with a safe tile at both ends, and the next row is one comprehension over the previous one.
// @example-params {rows1: 10, rows2: 10}
// @params {rows1: 40, rows2: 400000}

CYPHER 25
LET first = [c IN split(trim($data), '') | CASE c WHEN '^' THEN 1 ELSE 0 END]
LET n = size(first)
LET p = [rows IN [$rows1, $rows2] | reduce(s = {row: [0] + first + [0], safe: 0}, _ IN range(1, rows) |
  {row: [0] + [i IN range(1, n) | CASE WHEN s.row[i - 1] = s.row[i + 1] THEN 0 ELSE 1 END] + [0],
   safe: s.safe + n - reduce(t = 0, x IN s.row | t + x)}).safe]
RETURN p[0] AS part1, p[1] AS part2;
