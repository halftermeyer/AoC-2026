// Advent of Code 2016 - Day 7: Internet Protocol Version 7
// https://adventofcode.com/2016/day/7
// Each address is split on '[' then ']' into supernet and hypernet sequences; ABBA / ABA found by substring scans.

CYPHER 25
LET ips = [l IN split($data, '\n') WHERE size(l) > 0 | head([segs IN [split(l, '[')] |
  [[segs[0]] + [s IN segs[1..] | split(s, ']')[1]], [s IN segs[1..] | split(s, ']')[0]]]])]

LET part1 = size([ip IN ips WHERE
  any(s IN ip[0] WHERE any(i IN range(0, size(s) - 4) WHERE substring(s, i, 1) <> substring(s, i + 1, 1)
    AND substring(s, i, 1) = substring(s, i + 3, 1) AND substring(s, i + 1, 1) = substring(s, i + 2, 1)))
  AND none(s IN ip[1] WHERE any(i IN range(0, size(s) - 4) WHERE substring(s, i, 1) <> substring(s, i + 1, 1)
    AND substring(s, i, 1) = substring(s, i + 3, 1) AND substring(s, i + 1, 1) = substring(s, i + 2, 1)))])

// part 2: every ABA of the supernets, turned into its BAB, looked up in the hypernets
LET part2 = size([ip IN ips WHERE any(bab IN coll.flatten([s IN ip[0] | [i IN range(0, size(s) - 3)
    WHERE substring(s, i, 1) <> substring(s, i + 1, 1) AND substring(s, i, 1) = substring(s, i + 2, 1)
    | substring(s, i + 1, 1) + substring(s, i, 1) + substring(s, i + 1, 1)]])
  WHERE any(h IN ip[1] WHERE h CONTAINS bab))])

RETURN part1, part2;
