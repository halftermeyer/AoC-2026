// Advent of Code 2025 - Day 1  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/1

CYPHER 25
LET rots = [rot IN split($data, '\n') WHERE rot <> "" |
  CASE left(rot,1)
    WHEN 'L' THEN 100 - toInteger(substring(rot,1))
    ELSE toInteger(substring(rot,1))
  END
]
RETURN reduce(
  s = {dial: 50, counter: 0},
  delta IN rots |
  {
    dial: (s.dial + delta) % 100,
    counter: s.counter + CASE WHEN (s.dial + delta) % 100 = 0 THEN 1 ELSE 0 END
  }
).counter AS part1;

CYPHER 25
LET rots = [rot IN split($data, '\n') WHERE rot <> "" |
  {
    dir        : left(rot,1),
    distance   : toInteger(substring(rot,1)),
    full_rots  : toInteger(substring(rot,1)) / 100,
    clean_dist : toInteger(substring(rot,1)) % 100,
    motion     : CASE left(rot,1)
                   WHEN 'L' THEN 100 - (toInteger(substring(rot,1)) % 100)
                   ELSE toInteger(substring(rot,1)) % 100
                 END
  }
]
RETURN reduce(
  s = {dial: 50, counter: 0},
  r IN rots |
  {
    dial: (s.dial + r.motion) % 100,
    counter: s.counter
      + r.full_rots
      + CASE WHEN r.dir = 'L' AND 0 < s.dial < r.clean_dist THEN 1 ELSE 0 END
      + CASE WHEN r.dir = 'R' AND s.dial + r.clean_dist > 100 THEN 1 ELSE 0 END
      + CASE WHEN (s.dial + r.motion) % 100 = 0 THEN 1 ELSE 0 END
  }
).counter AS part2;
