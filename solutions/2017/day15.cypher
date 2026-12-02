// Advent of Code 2017 - Day 15: Dueling Generators
// https://adventofcode.com/2017/day/15
// CS: LCG simulation, 40M steps (part 2: ~40M) as 1000 x 1000 nested reduces over a small list state
// (a list state with the products recomputed inline is ~3x faster than a map + head([x IN [...]]) bindings)
// | Graph: none

CYPHER 25
LET starts = [l IN split($data, '\n') WHERE size(trim(l)) > 0 | toInteger(last(split(trim(l), ' ')))]
LET r = reduce(s = [starts[0], starts[1], 0], o IN range(1, 40) |
  reduce(s = s, m IN range(1, 1000) |
    reduce(s = s, i IN range(1, 1000) |
      [s[0] * 16807 % 2147483647, s[1] * 48271 % 2147483647,
       s[2] + CASE WHEN s[0] * 16807 % 2147483647 % 65536 = s[1] * 48271 % 2147483647 % 65536 THEN 1 ELSE 0 END])))
LET part1 = r[2]
// part 2: A keeps only multiples of 4, B multiples of 8; one step per iteration advances each generator whose
// value is not yet kept; when both are kept the pair is judged and both move on. Stop after 5M pairs.
// state: [a, b, matches, pairs]
LET a0 = starts[0] * 16807 % 2147483647
LET b0 = starts[1] * 48271 % 2147483647
LET r2 = reduce(s = [a0, b0, 0, 0], o IN range(1, 60) |
  CASE WHEN s[3] >= 5000000 THEN s ELSE
  reduce(s = s, m IN range(1, 1000) |
    CASE WHEN s[3] >= 5000000 THEN s ELSE
    reduce(s = s, i IN range(1, 1000) |
      CASE WHEN s[3] >= 5000000 THEN s
      WHEN s[0] % 4 = 0 AND s[1] % 8 = 0 THEN
        [s[0] * 16807 % 2147483647, s[1] * 48271 % 2147483647,
         s[2] + CASE WHEN s[0] % 65536 = s[1] % 65536 THEN 1 ELSE 0 END, s[3] + 1]
      ELSE
        [CASE WHEN s[0] % 4 = 0 THEN s[0] ELSE s[0] * 16807 % 2147483647 END,
         CASE WHEN s[1] % 8 = 0 THEN s[1] ELSE s[1] * 48271 % 2147483647 END, s[2], s[3]]
      END) END) END)
LET part2 = r2[2]
RETURN part1, part2;
