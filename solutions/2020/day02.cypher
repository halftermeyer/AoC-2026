// Advent of Code 2020 - Day 2: Password Philosophy
// https://adventofcode.com/2020/day/2
// $data = puzzle input. Statements end with ';' at end of line.

CYPHER 25
// "1-3 a: abcde" -> [lo, hi, letter, password]
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [toInteger(split(split(l, ' ')[0], '-')[0]),
   toInteger(split(split(l, ' ')[0], '-')[1]),
   left(split(l, ' ')[1], 1),
   split(l, ' ')[2]]]
RETURN
  // part 1: the letter count is within [lo, hi]
  size([r IN rows WHERE r[0] <= size(split(r[3], r[2])) - 1 <= r[1]]) AS part1,
  // part 2: exactly one of positions lo, hi (1-based) holds the letter
  size([r IN rows WHERE (substring(r[3], r[0] - 1, 1) = r[2]) <> (substring(r[3], r[1] - 1, 1) = r[2])]) AS part2;
