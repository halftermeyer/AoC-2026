// Advent of Code 2022 - Day 1: Calorie Counting  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/1
// Port: LOAD CSV (whole file as one row, blank lines = null) -> split($data, '\n') with '' -> null;
// apoc.coll.split(line, -1) -> reduce that starts a new sublist at each -1.

CYPHER 25
WITH [x IN split($data, '\n') | toInteger(coalesce(CASE x WHEN '' THEN null ELSE x END, "-1"))] AS line
UNWIND reduce(acc = [[]], x IN line |
  CASE x WHEN -1 THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH value AS inventory
UNWIND inventory AS cals
WITH inventory, sum(cals) AS cals ORDER BY cals DESC LIMIT 1
RETURN cals AS part1;

CYPHER 25
WITH [x IN split($data, '\n') | toInteger(coalesce(CASE x WHEN '' THEN null ELSE x END, "-1"))] AS line
UNWIND reduce(acc = [[]], x IN line |
  CASE x WHEN -1 THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH value AS inventory
UNWIND inventory AS cals
WITH inventory, sum(cals) AS cals ORDER BY cals DESC LIMIT 3
RETURN sum(cals) AS part2;
