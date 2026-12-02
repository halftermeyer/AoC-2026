// Advent of Code 2020 - Day 19: Monster Messages
// https://adventofcode.com/2020/day/19
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: part 1 = 2 (it has no rules 8 / 11, so its part 2 is meaningless).
// Example 2: part 1 = 3, part 2 = 12.
// Every rule becomes a regular expression, resolved bottom-up (a rule is built once all its sub-rules
// are); a message is valid when it matches rule 0's regex (=~ is a full match).
// Part 2 replaces rule 8 by (r42)+ and rule 11 by r42{k} r31{k} for k = 1..$maxk (a regex cannot count;
// k <= 5 suffices on the real input: messages have at most 96 characters, r42 and r31 match 8 each).
// @params {maxk: 5}
// @example-params {maxk: 5}
// @example2-params {maxk: 5}

CYPHER 25
LET blocks = split($data, '\n\n')
LET defs = [l IN split(blocks[0], '\n') WHERE trim(l) <> '' |
  [toInteger(split(l, ':')[0]), trim(split(l, ':')[1])]]
LET msgs = [m IN split(blocks[1], '\n') WHERE trim(m) <> '' | trim(m)]
LET n = coll.max([d IN defs | d[0]]) + 1
// rules[i] = null (no such rule) or [letter, alternatives]: letter for "a" / "b", else null and
// alternatives = lists of sub-rule ids
LET rules = [i IN range(0, n - 1) | head([d IN defs WHERE d[0] = i |
  CASE WHEN d[1] STARTS WITH '"' THEN [substring(d[1], 1, 1), []]
       ELSE [null, [alt IN split(d[1], '|') | [t IN split(trim(alt), ' ') | toInteger(t)]]] END])]
UNWIND [1, 2] AS part
LET res = reduce(res = [i IN range(0, n - 1) | null], pass IN range(1, n) |
  CASE WHEN res[0] IS NOT NULL THEN res ELSE
  [i IN range(0, n - 1) |
    CASE
      WHEN res[i] IS NOT NULL OR rules[i] IS NULL THEN res[i]
      WHEN rules[i][0] IS NOT NULL THEN rules[i][0]
      WHEN any(t IN coll.flatten(rules[i][1]) WHERE res[t] IS NULL) THEN null
      WHEN part = 2 AND i = 8 THEN '(?:' + res[42] + ')+'
      WHEN part = 2 AND i = 11 THEN '(?:' + string.join([k IN range(1, $maxk) |
        '(?:' + res[42] + '){' + toString(k) + '}(?:' + res[31] + '){' + toString(k) + '}'], '|') + ')'
      ELSE '(?:' + string.join([alt IN rules[i][1] | string.join([t IN alt | res[t]], '')], '|') + ')'
    END]
  END)
WITH part, size([m IN msgs WHERE m =~ res[0]]) AS valid
RETURN collect(CASE part WHEN 1 THEN valid END)[0] AS part1,
       collect(CASE part WHEN 2 THEN valid END)[0] AS part2;
