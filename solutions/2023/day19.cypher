// Advent of Code 2023 - Day 19: Aplenty
// https://adventofcode.com/2023/day/19
// No graph. Workflows become a list of names and a parallel list of rules ([category index, op, value, target];
// category -1 for the fallback rule), looked up with coll.indexOf.
// Part 1 walks each part through the workflows. Part 2 pushes 4-D boxes of ratings ([lo, hi] per category) through
// the workflows generation by generation: each rule splits a box into the matching piece (sent to its target) and
// the rest (checked against the next rule); boxes reaching A add their volume.

CYPHER 25
LET blocks = split($data, '\n\n')
LET wlines = split(blocks[0], '\n')
LET names = [l IN wlines | split(l, '{')[0]]
LET rules = [l IN wlines |
  [r IN split(substring(split(l, '{')[1], 0, size(split(l, '{')[1]) - 1), ',') |
    CASE WHEN r CONTAINS ':'
         THEN [string.indexOf('xmas', substring(r, 0, 1)), substring(r, 1, 1),
               toInteger(substring(split(r, ':')[0], 2)), split(r, ':')[1]]
         ELSE [-1, '', 0, r] END]]
LET parts = [l IN split(blocks[1], '\n') |
  [kv IN split(substring(l, 1, size(l) - 2), ',') | toInteger(split(kv, '=')[1])]]
LET part1 = reduce(t = 0, p IN parts |
  t + CASE reduce(wf = 'in', i IN range(1, 1000) |
             CASE WHEN wf IN ['A', 'R'] THEN wf
                  ELSE [r IN rules[coll.indexOf(names, wf)]
                        WHERE r[0] = -1 OR (r[1] = '<' AND p[r[0]] < r[2]) OR (r[1] = '>' AND p[r[0]] > r[2])][0][3] END)
      WHEN 'A' THEN p[0] + p[1] + p[2] + p[3] ELSE 0 END)
// part 2: item = [workflow, [x1, x2, m1, m2, a1, a2, s1, s2]] (inclusive bounds)
LET res = reduce(st = {acc: 0, items: [['in', [1, 4000, 1, 4000, 1, 4000, 1, 4000]]]}, gen IN range(1, 100) |
  CASE WHEN size(st.items) = 0 THEN st ELSE
  reduce(nx = {acc: st.acc, items: []},
         out IN coll.flatten([it IN st.items |
           reduce(w = {rem: it[1], out: []}, r IN rules[coll.indexOf(names, it[0])] |
             CASE WHEN w.rem IS NULL THEN w
                  WHEN r[0] = -1 THEN {rem: null, out: w.out + [[r[3], w.rem]]}
                  ELSE {rem: [i IN range(0, 7) |
                               CASE WHEN r[1] = '<' AND i = 2 * r[0] AND w.rem[i] < r[2] THEN r[2]
                                    WHEN r[1] = '>' AND i = 2 * r[0] + 1 AND w.rem[i] > r[2] THEN r[2]
                                    ELSE w.rem[i] END],
                        out: w.out + [[r[3], [i IN range(0, 7) |
                               CASE WHEN r[1] = '<' AND i = 2 * r[0] + 1 AND w.rem[i] > r[2] - 1 THEN r[2] - 1
                                    WHEN r[1] = '>' AND i = 2 * r[0] AND w.rem[i] < r[2] + 1 THEN r[2] + 1
                                    ELSE w.rem[i] END]]]} END).out]) |
         CASE WHEN out[0] = 'R' OR any(k IN range(0, 3) WHERE out[1][2 * k] > out[1][2 * k + 1]) THEN nx
              WHEN out[0] = 'A' THEN {acc: nx.acc + reduce(v = 1, k IN range(0, 3) | v * (out[1][2 * k + 1] - out[1][2 * k] + 1)),
                                      items: nx.items}
              ELSE {acc: nx.acc, items: nx.items + [out]} END) END)
RETURN part1, res.acc AS part2;
