// Advent of Code 2026 - Day 2: Fulminating Farmland
// https://adventofcode.com/2026/day/2
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: obbvb (part 1 = 16). Example 2: rybryb (part 2 example, rearranged total = 32).

// part 1
LET cycle = "roygbv"
LET n = char_length(cycle)
RETURN reduce(s = {pos: 0, total: 0}, c IN split($data, '') |
  {pos: string.indexOf(cycle, c),
   total: s.total + (string.indexOf(cycle, c) - s.pos + n - 1) % n + 1}).total AS part1;

// part 2: greedy, always the furthest move still available
LET cycle = "roygbv"
LET n = char_length(cycle)
LET chars = split($data, '')
RETURN reduce(s = {pos: 0, total: 0, left: [c IN split(cycle, '') | size([x IN chars WHERE x = c])]},
              step IN range(1, size(chars)) |
  // furthest move still available: distance n (same color), then n - 1, ... 1
  head([d IN [head([d IN range(n, 1, -1) WHERE s.left[(s.pos + d) % n] > 0])] |
    {pos: (s.pos + d) % n,
     total: s.total + d,
     left: [i IN range(0, n - 1) | s.left[i] - CASE i WHEN (s.pos + d) % n THEN 1 ELSE 0 END]}])
).total AS part2;
