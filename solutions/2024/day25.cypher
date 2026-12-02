// Advent of Code 2024 - Day 25: Code Chronicle
// https://adventofcode.com/2024/day/25
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: each schematic becomes its column heights (number of '#' per column minus 1); locks have a full
// top row. A key fits a lock when every column's heights sum to at most 5. (Day 25 has no part 2 puzzle.)

CYPHER 25
LET blocks = [b IN split($data, '\n\n') WHERE trim(b) <> '' | [r IN split(trim(b), '\n') | split(trim(r), '')]]
LET shapes = [b IN blocks | [b[0][0] = '#',
  [c IN range(0, size(b[0]) - 1) | size([r IN b WHERE r[c] = '#']) - 1]]]
LET locks = [s IN shapes WHERE s[0] | s[1]]
LET keys = [s IN shapes WHERE NOT s[0] | s[1]]
RETURN reduce(n = 0, l IN locks |
  n + size([k IN keys WHERE all(c IN range(0, size(l) - 1) WHERE l[c] + k[c] <= 5)])) AS part1;
