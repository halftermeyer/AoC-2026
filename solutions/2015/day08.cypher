// Advent of Code 2015 - Day 8: Matchsticks
// https://adventofcode.com/2015/day/8
// Memory length: drop the quotes, turn every escaped backslash pair into one placeholder character (escapes are
// read left to right, so a non-overlapping replace is exact), then each remaining \" saves 1 and each \xHH saves 3.
// Encoded length: 2 new quotes + one extra character per " and per \.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
UNWIND lines AS line
LET inner = replace(substring(line, 1, size(line) - 2), '\\\\', '#')
LET mem = size(inner)
          - (size(inner) - size(replace(inner, '\\"', ''))) / 2
          - 3 * ((size(inner) - size(replace(inner, '\\x', ''))) / 2)
LET enc = size(line) + 2
          + (size(line) - size(replace(line, '"', '')))
          + (size(line) - size(replace(line, '\\', '')))
RETURN sum(size(line) - mem) AS part1, sum(enc - size(line)) AS part2;
