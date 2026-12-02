// Advent of Code 2022 - Day 4: Camp Cleanup  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/4
// Port: LOAD CSV ... FIELDTERMINATOR "," -> split(line, ","); linenumber() -> list index.

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS pair
WITH pair, split(lines[pair-1], ",") AS line
WITH
  pair,
  [x IN line | [bound IN split(x,"-")|toInteger(bound)]] AS assignments
WITH
    pair,
    assignments,
    assignments[0][0] AS e1_from,
    assignments[0][1] AS e1_to,
    assignments[1][0] AS e2_from,
    assignments[1][1] AS e2_to
WHERE e1_from <= e2_from <= e2_to <= e1_to
    OR e2_from <= e1_from <= e1_to <= e2_to
RETURN count(*) AS part1;

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS pair
WITH pair, split(lines[pair-1], ",") AS line
WITH
  pair,
  [x IN line | [bound IN split(x,"-")|toInteger(bound)]] AS assignments
WITH
    pair,
    assignments,
    assignments[0][0] AS e1_from,
    assignments[0][1] AS e1_to,
    assignments[1][0] AS e2_from,
    assignments[1][1] AS e2_to
WHERE NOT e1_to < e2_from
    AND NOT e2_to < e1_from
RETURN count(*) AS part2;
