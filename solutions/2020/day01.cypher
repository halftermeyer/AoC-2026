// Advent of Code 2020 - Day 1: Report Repair
// https://adventofcode.com/2020/day/1
// $data = puzzle input. Statements end with ';' at end of line.

CYPHER 25
LET nums = [l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(l))]
// part 1: an entry whose complement to 2020 is also an entry (2020 is not 2 * an entry)
LET a = head([x IN nums WHERE (2020 - x) IN nums AND 2 * x <> 2020])
// part 2: a pair (i < j) whose complement is a third entry, at another index
LET n = size(nums)
LET triple = head([p IN coll.flatten([i IN range(0, n - 2) |
                      [j IN range(i + 1, n - 1) | [nums[i], nums[j]]]])
                   WHERE (2020 - p[0] - p[1]) IN nums AND 2020 - p[0] - p[1] <> p[0]
                     AND 2020 - p[0] - p[1] <> p[1]])
RETURN a * (2020 - a) AS part1,
       triple[0] * triple[1] * (2020 - triple[0] - triple[1]) AS part2;
