// Advent of Code 2020 - Day 5: Binary Boarding
// https://adventofcode.com/2020/day/5
// $data = puzzle input. Statements end with ';' at end of line.
// Example: the four boarding passes of the page (part 1 = 820; part 2 has no example).

CYPHER 25
// the boarding pass is the seat ID in binary: B and R are 1, F and L are 0
LET ids = [l IN split($data, '\n') WHERE trim(l) <> '' |
  reduce(s = 0, c IN split(trim(l), '') | 2 * s + CASE WHEN c IN ['B', 'R'] THEN 1 ELSE 0 END)]
LET lo = coll.min(ids)
LET hi = coll.max(ids)
// part 2: the only ID missing between the lowest and the highest
RETURN hi AS part1,
       head([x IN range(lo, hi) WHERE NOT x IN ids]) AS part2;
