// Advent of Code 2020 - Day 18: Operation Order
// https://adventofcode.com/2020/day/18
// $data = puzzle input. Statements end with ';' at end of line.
// Example (the six expressions of the puzzle): part 1 = 71 + 51 + 26 + 437 + 12240 + 13632 = 26457,
// part 2 = 231 + 51 + 46 + 1445 + 669060 + 23340 = 694173.
// One character scanner per line (reduce) with a stack of frames, one frame per open parenthesis.
// Part 1 frame: [value, op] (left to right). Part 2 frame: [product, sum]: '+' keeps adding to sum,
// '*' folds sum into product, so additions bind tighter. Numbers are single digits.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | split(replace(trim(l), ' ', ''), '')]
LET p1 = [cs IN lines | reduce(st = [[0, '+']], c IN cs |
  CASE c
    WHEN '(' THEN st + [[0, '+']]
    WHEN ')' THEN st[..-2] + [[CASE st[-2][1] WHEN '+' THEN st[-2][0] + st[-1][0] ELSE st[-2][0] * st[-1][0] END,
                              st[-2][1]]]
    WHEN '+' THEN st[..-1] + [[st[-1][0], '+']]
    WHEN '*' THEN st[..-1] + [[st[-1][0], '*']]
    ELSE st[..-1] + [[CASE st[-1][1] WHEN '+' THEN st[-1][0] + toInteger(c) ELSE st[-1][0] * toInteger(c) END,
                      st[-1][1]]]
  END)[0][0]]
LET p2 = [cs IN lines | reduce(st = [[1, 0]], c IN cs |
  CASE c
    WHEN '(' THEN st + [[1, 0]]
    WHEN ')' THEN st[..-2] + [[st[-2][0], st[-2][1] + st[-1][0] * st[-1][1]]]
    WHEN '+' THEN st
    WHEN '*' THEN st[..-1] + [[st[-1][0] * st[-1][1], 0]]
    ELSE st[..-1] + [[st[-1][0], st[-1][1] + toInteger(c)]]
  END)]
RETURN reduce(s = 0, v IN p1 | s + v) AS part1,
       reduce(s = 0, st IN p2 | s + st[0][0] * st[0][1]) AS part2;
