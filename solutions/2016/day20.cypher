// Advent of Code 2016 - Day 20: Firewall Rules
// https://adventofcode.com/2016/day/20
// Sweep the blocked ranges sorted by start, keeping the lowest IP not yet covered; every gap before the
// next range is a run of allowed IPs.
// @example-params {maxip: 9}
// @params {maxip: 4294967295}

CYPHER 25
LET ranges = coll.sort([l IN split($data, '\n') WHERE l <> '' | [p IN split(l, '-') | toInteger(p)]])
LET sweep = reduce(s = {next: 0, first: -1, allowed: 0}, r IN ranges |
  {next: CASE WHEN r[1] + 1 > s.next THEN r[1] + 1 ELSE s.next END,
   first: CASE WHEN s.first < 0 AND r[0] > s.next THEN s.next ELSE s.first END,
   allowed: s.allowed + CASE WHEN r[0] > s.next THEN r[0] - s.next ELSE 0 END})
RETURN CASE WHEN sweep.first >= 0 THEN sweep.first ELSE sweep.next END AS part1,
       sweep.allowed + CASE WHEN $maxip + 1 > sweep.next THEN $maxip + 1 - sweep.next ELSE 0 END AS part2;
