// Advent of Code 2016 - Day 10: Balance Bots
// https://adventofcode.com/2016/day/10
// Fixed point on lists indexed by bot id: a bot's chips = its input values + the low/high chip of every bot
// that holds two chips and gives to it. At most one new bot fires per round, so #bots rounds suffice.
// @params {a: 61, b: 17}
// @example-params {a: 5, b: 2}

CYPHER 25
LET ps = [l IN split($data, '\n') WHERE size(l) > 0 | split(l, ' ')]
LET values = [p IN ps WHERE p[0] = 'value' | [toInteger(p[1]), toInteger(p[5])]]
LET rules = [p IN ps WHERE p[0] = 'bot' | [toInteger(p[1]), p[5], toInteger(p[6]), p[10], toInteger(p[11])]]
LET nb = reduce(m = 0, r IN rules | CASE WHEN r[0] >= m THEN r[0] + 1 ELSE m END)
LET no = coll.max([r IN rules WHERE r[1] = 'output' | r[2]] + [r IN rules WHERE r[3] = 'output' | r[4]]) + 1
LET rule = [b IN range(0, nb - 1) | head([r IN rules WHERE r[0] = b])]
LET init = [b IN range(0, nb - 1) | [v IN values WHERE v[1] = b | v[0]]]
LET lowFrom = [b IN range(0, nb - 1) | [r IN rules WHERE r[1] = 'bot' AND r[2] = b | r[0]]]
LET highFrom = [b IN range(0, nb - 1) | [r IN rules WHERE r[3] = 'bot' AND r[4] = b | r[0]]]
LET chips = reduce(cur = init, _ IN range(0, nb) |
  [b IN range(0, nb - 1) | init[b]
    + [c IN lowFrom[b] WHERE size(cur[c]) = 2 | coll.min(cur[c])]
    + [c IN highFrom[b] WHERE size(cur[c]) = 2 | coll.max(cur[c])]])
LET outputs = [o IN range(0, no - 1) |
  [r IN rules WHERE r[1] = 'output' AND r[2] = o AND size(chips[r[0]]) = 2 | coll.min(chips[r[0]])]
  + [r IN rules WHERE r[3] = 'output' AND r[4] = o AND size(chips[r[0]]) = 2 | coll.max(chips[r[0]])]]

RETURN head([b IN range(0, nb - 1) WHERE $a IN chips[b] AND $b IN chips[b]]) AS part1,
  outputs[0][0] * outputs[1][0] * outputs[2][0] AS part2;
