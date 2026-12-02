// Advent of Code 2020 - Day 6: Custom Customs
// https://adventofcode.com/2020/day/6
// $data = puzzle input. Statements end with ';' at end of line.

CYPHER 25
LET groups = [g IN split($data, '\n\n') WHERE trim(g) <> '' |
  [l IN split(trim(g), '\n') WHERE trim(l) <> '' | trim(l)]]
RETURN
  // part 1: questions anyone in the group answered
  reduce(t = 0, g IN groups | t + size(coll.distinct(coll.flatten([l IN g | split(l, '')])))) AS part1,
  // part 2: questions everyone in the group answered
  reduce(t = 0, g IN groups | t + size([c IN split(g[0], '') WHERE all(l IN g WHERE l CONTAINS c)])) AS part2;
