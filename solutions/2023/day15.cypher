// Advent of Code 2023 - Day 15: Lens Library
// https://adventofcode.com/2023/day/15
// No graph. HASH is a reduce over the character codes (index in the printable ASCII string + 32).
// Part 2 folds the steps over a list of 256 boxes, each a list of [label, focal length] pairs.

CYPHER 25
LET asc = split(' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~', '')
LET steps = split(replace($data, '\n', ''), ',')
LET part1 = reduce(t = 0, st IN steps | t + reduce(h = 0, ch IN split(st, '') | (h + coll.indexOf(asc, ch) + 32) * 17 % 256))
LET ops = [st IN steps |
  CASE WHEN st ENDS WITH '-' THEN [substring(st, 0, size(st) - 1), 0]
       ELSE [split(st, '=')[0], toInteger(split(st, '=')[1])] END]
LET ops2 = [op IN ops | [op[0], op[1], reduce(h = 0, ch IN split(op[0], '') | (h + coll.indexOf(asc, ch) + 32) * 17 % 256)]]
LET boxes = reduce(bs = [b IN range(0, 255) | []], op IN ops2 |
  [b IN range(0, 255) |
    CASE WHEN b <> op[2] THEN bs[b]
         WHEN op[1] = 0 THEN [l IN bs[b] WHERE l[0] <> op[0]]
         WHEN any(l IN bs[b] WHERE l[0] = op[0]) THEN [l IN bs[b] | CASE WHEN l[0] = op[0] THEN [l[0], op[1]] ELSE l END]
         ELSE bs[b] + [[op[0], op[1]]] END])
RETURN part1,
       reduce(t = 0, b IN range(0, 255) |
         t + reduce(u = 0, s IN range(0, size(boxes[b]) - 1) | u + (b + 1) * (s + 1) * boxes[b][s][1])) AS part2;
