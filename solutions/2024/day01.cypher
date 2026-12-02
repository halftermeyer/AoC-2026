// Advent of Code 2024 - Day 1: Historian Hysteria
// https://adventofcode.com/2024/day/1
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: two sorted columns; part 2 counts each left value in the right column.

// part 1: pair the sorted columns, sum the distances
CYPHER 25
LET rows = [line IN split($data, '\n') WHERE trim(line) <> '' |
  [x IN split(line, ' ') WHERE x <> '' | toInteger(x)]]
LET left = coll.sort([r IN rows | r[0]])
LET right = coll.sort([r IN rows | r[1]])
RETURN reduce(t = 0, i IN range(0, size(left) - 1) | t + abs(left[i] - right[i])) AS part1;

// part 2: similarity score, grouped on the right column's values
CYPHER 25
LET rows = [line IN split($data, '\n') WHERE trim(line) <> '' |
  [x IN split(line, ' ') WHERE x <> '' | toInteger(x)]]
UNWIND rows AS r
WITH r[1] AS v, count(*) AS n
WITH collect([v, n]) AS counts
LET rows = [line IN split($data, '\n') WHERE trim(line) <> '' |
  [x IN split(line, ' ') WHERE x <> '' | toInteger(x)]]
UNWIND rows AS r
RETURN sum(r[0] * coalesce(head([c IN counts WHERE c[0] = r[0] | c[1]]), 0)) AS part2;
