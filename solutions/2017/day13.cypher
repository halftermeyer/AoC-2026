// Advent of Code 2017 - Day 13: Packet Scanners  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2017/day/13
// AoC 2017 Day 13: Packet Scanners
// Port: range(0, 10000000) hits the range() size limit (768 MB value) -> 10000 x 1000 nested reduce,
// the outer step skipping once found.
// CS: Modular arithmetic | Graph: none

CYPHER 25
LET scanners = [l IN split($data, '\n') WHERE size(l) > 0 |
  head([parts IN [split(l, ': ')] |
    {depth: toInteger(trim(parts[0])), range: toInteger(trim(parts[1]))}])]

LET part1 = reduce(s=0, sc IN scanners |
  s + CASE WHEN sc.depth % (2*(sc.range-1)) = 0 THEN sc.depth * sc.range ELSE 0 END)

LET part2 = reduce(s={delay:0, found:false}, block IN range(0, 9999) |
  CASE WHEN s.found THEN s ELSE
  reduce(s = s, try IN range(block * 1000, block * 1000 + 999) |
  CASE WHEN s.found THEN s ELSE
    CASE WHEN size([sc IN scanners WHERE (try+sc.depth) % (2*(sc.range-1)) = 0]) = 0
      THEN {delay:try, found:true}
      ELSE s END
  END
  ) END
).delay

RETURN part1, part2;
