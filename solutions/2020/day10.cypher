// Advent of Code 2020 - Day 10: Adapter Array
// https://adventofcode.com/2020/day/10
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: part 1 = 35, part 2 = 8. Example 2: part 1 = 220, part 2 = 19208.

CYPHER 25
LET xs = coll.sort([l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(l))])
LET chain = [0] + xs + [xs[-1] + 3]
LET diffs = [i IN range(1, size(chain) - 1) | chain[i] - chain[i - 1]]
// part 2: number of ways to reach each joltage = sum over the (at most 3) previous joltages within 3:
// the state keeps only the last three [joltage, ways] pairs
LET ways = reduce(last = [[0, 1]], j IN chain[1..] |
  [pair IN last WHERE j - pair[0] <= 3][-2..] +
  [[j, reduce(w = 0, pair IN last | w + CASE WHEN j - pair[0] <= 3 THEN pair[1] ELSE 0 END)]])
RETURN size([d IN diffs WHERE d = 1]) * size([d IN diffs WHERE d = 3]) AS part1,
       ways[-1][1] AS part2;
