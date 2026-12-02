// Advent of Code 2016 - Day 15: Timing is Everything
// https://adventofcode.com/2016/day/15
// Chinese remainder by sieving: disc i (size n, start p) needs (p + t + i) % n = 0; fold the discs keeping
// the smallest t and the step (product of the sizes so far), trying t, t + step, ... (n candidates per disc).
// Part 2 adds a disc of 11 positions at position 0 below the last one.

CYPHER 25
LET discs = [l IN split($data, '\n') WHERE size(l) > 0 | head([w IN [split(replace(replace(l, '#', ''), '.', ''), ' ')] |
  [toInteger(w[1]), toInteger(w[3]), toInteger(w[11])]])]

LET res = [ds IN [discs, discs + [[size(discs) + 1, 11, 0]]] | reduce(st = [0, 1], d IN ds |
  [head([k IN range(0, d[1] - 1) WHERE (d[2] + st[0] + k * st[1] + d[0]) % d[1] = 0 | st[0] + k * st[1]]), st[1] * d[1]])[0]]

RETURN res[0] AS part1, res[1] AS part2;
