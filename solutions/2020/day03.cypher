// Advent of Code 2020 - Day 3: Toboggan Trajectory
// https://adventofcode.com/2020/day/3
// $data = puzzle input. Statements end with ';' at end of line.

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET w = size(rows[0])
// trees hit for each slope [right, down]; the pattern repeats to the right (column mod w)
LET trees = [s IN [[3, 1], [1, 1], [5, 1], [7, 1], [1, 2]] |
  size([i IN range(0, (size(rows) - 1) / s[1]) WHERE substring(rows[i * s[1]], (i * s[0]) % w, 1) = '#'])]
RETURN trees[0] AS part1,
       reduce(p = 1, t IN trees | p * t) AS part2;
