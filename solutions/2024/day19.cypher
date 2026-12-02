// Advent of Code 2024 - Day 19: Linen Layout
// https://adventofcode.com/2024/day/19
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: the towel patterns are grouped by length (byLen[L] = patterns of length L). Per design, a reduce
// from the end counts the ways to build each suffix: ways(i) = sum over L of ways(i + L) when the L characters
// at i are in byLen[L]. The accumulator is the list [ways(i + 1), ways(i + 2), ...], so ways(i + L) is
// acc[L - 1]. Part 1 counts designs with at least one way, part 2 sums the ways.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET pats = [p IN split(lines[0], ',') | trim(p)]
LET maxL = coll.max([p IN pats | size(p)])
LET byLen = [L IN range(0, maxL) | [p IN pats WHERE size(p) = L]]
UNWIND lines[1..] AS d
LET ways = reduce(acc = [1], i IN range(size(d) - 1, 0, -1) |
  [reduce(w = 0, L IN range(1, coll.min([maxL, size(d) - i])) |
     w + CASE WHEN substring(d, i, L) IN byLen[L] THEN acc[L - 1] ELSE 0 END)] + acc)[0]
RETURN count(CASE WHEN ways > 0 THEN 1 END) AS part1, sum(ways) AS part2;
