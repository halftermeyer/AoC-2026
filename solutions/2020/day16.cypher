// Advent of Code 2020 - Day 16: Ticket Translation
// https://adventofcode.com/2020/day/16
// $data = puzzle input. Statements end with ';' at end of line.
// Part 2 multiplies the fields of your ticket whose name starts with $prefix.
// Example 1: part 1 = 71. Example 2 (prefix '': every field): part 2 = 12 * 11 * 13 = 1716.
// @params {prefix: "departure"}
// @example-params {prefix: "departure"}
// @example2-params {prefix: ""}

CYPHER 25
LET sections = split(trim($data), '\n\n')
// rules: [name, lo1, hi1, lo2, hi2]
LET rules = [l IN split(sections[0], '\n') WHERE trim(l) <> '' |
  [split(l, ': ')[0]] + [b IN split(replace(split(l, ': ')[1], ' or ', '-'), '-') | toInteger(trim(b))]]
LET mine = [x IN split(trim(split(sections[1], '\n')[1]), ',') | toInteger(x)]
LET nearby = [l IN split(sections[2], '\n')[1..] WHERE trim(l) <> '' | [x IN split(trim(l), ',') | toInteger(x)]]
// part 1: values that fit no rule
LET fits = [r IN rules | [r[1], r[2], r[3], r[4]]]
LET errorRate = reduce(s = 0, t IN nearby | s + reduce(e = 0, v IN t |
  e + CASE WHEN any(r IN fits WHERE r[0] <= v <= r[1] OR r[2] <= v <= r[3]) THEN 0 ELSE v END))
// part 2: valid tickets (incl. mine); candidates of each rule = positions where every valid value fits it
LET valid = [mine] + [t IN nearby WHERE all(v IN t WHERE any(r IN fits WHERE r[0] <= v <= r[1] OR r[2] <= v <= r[3]))]
LET F = size(mine)
LET cands = [r IN rules | [p IN range(0, F - 1)
  WHERE all(t IN valid WHERE r[1] <= t[p] <= r[2] OR r[3] <= t[p] <= r[4])]]
// elimination: a rule with a single position left takes it; repeat (at most one round per rule)
LET pos = reduce(asg = [r IN rules | null], round IN range(1, size(rules)) |
  reduce(x = null, taken IN [[a IN asg WHERE a IS NOT NULL]] |
    [i IN range(0, size(rules) - 1) |
      CASE WHEN asg[i] IS NOT NULL THEN asg[i]
           WHEN size([p IN cands[i] WHERE NOT p IN taken]) = 1 THEN [p IN cands[i] WHERE NOT p IN taken][0]
      END]))
RETURN errorRate AS part1,
       reduce(prod = 1, i IN [i IN range(0, size(rules) - 1) WHERE rules[i][0] STARTS WITH $prefix] |
         prod * mine[pos[i]]) AS part2;
