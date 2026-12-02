// Advent of Code 2024 - Day 2: Red-Nosed Reports
// https://adventofcode.com/2024/day/2
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: a report is safe when all its consecutive differences are in 1..3, or all in -3..-1.
// Part 2 also tries every copy of the report with one level removed.

// part 1
CYPHER 25
UNWIND split($data, '\n') AS line
WITH [x IN split(line, ' ') WHERE x <> '' | toInteger(x)] AS r WHERE size(r) > 0
LET d = [i IN range(1, size(r) - 1) | r[i] - r[i - 1]]
WITH r WHERE all(x IN d WHERE 1 <= x <= 3) OR all(x IN d WHERE -3 <= x <= -1)
RETURN count(r) AS part1;

// part 2
CYPHER 25
UNWIND split($data, '\n') AS line
WITH [x IN split(line, ' ') WHERE x <> '' | toInteger(x)] AS r WHERE size(r) > 0
LET variants = [r] + [k IN range(0, size(r) - 1) | r[..k] + r[k + 1..]]
WITH r WHERE any(v IN variants WHERE
  all(i IN range(1, size(v) - 1) WHERE 1 <= v[i] - v[i - 1] <= 3) OR
  all(i IN range(1, size(v) - 1) WHERE 1 <= v[i - 1] - v[i] <= 3))
RETURN count(r) AS part2;
