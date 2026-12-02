// Advent of Code 2026 - Day 2: Fulminating Farmland
// https://adventofcode.com/2026/day/2
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: obbvb (part 1 = 16). Example 2: rybryb (part 2 example, rearranged total = 32).

// part 1
LET cycle = "roygbv"
RETURN reduce(s = {pos: 0, total: 0}, c IN split($data, '') |
  {pos: string.indexOf(cycle, c),
   total: s.total + (string.indexOf(cycle, c) - s.pos + 5) % 6 + 1}).total AS part1;

// part 2: greedy, always the furthest move still available
LET cycle = "roygbv"
LET chars = split($data, '')
RETURN reduce(s = {pos: 0, total: 0, left: [c IN split(cycle, '') | size([x IN chars WHERE x = c])]},
              step IN range(1, size(chars)) |
  // furthest move still available: distance 6 (same color), then 5, 4, ... 1
  head([d IN [head([d IN range(6, 1, -1) WHERE s.left[(s.pos + d) % 6] > 0])] |
    {pos: (s.pos + d) % 6,
     total: s.total + d,
     left: [i IN range(0, 5) | s.left[i] - CASE i WHEN (s.pos + d) % 6 THEN 1 ELSE 0 END]}])
).total AS part2;
