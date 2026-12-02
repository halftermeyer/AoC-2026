// Advent of Code 2026 - Day 2: Fulminating Farmland
// https://adventofcode.com/2026/day/2
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: obbvb (part 1 = 16). Example 2: rybryb (part 2 example, rearranged total = 32).

// part 1
LET cycle = "roygbv"
RETURN reduce(s = {pos: 0, total: 0}, c IN split($data, '') |
  {pos: string.indexOf(cycle, c),
   total: s.total + (string.indexOf(cycle, c) - s.pos + 5) % 6 + 1}).total AS part1;
