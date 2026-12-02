// Advent of Code 2022 - Day 9: Rope Bridge
// https://adventofcode.com/2022/day/9
// Rewrite (2025 style): the original moved Knot nodes along IS_AT relationships to Position nodes, one
// runMany script per step; on Relate the delete + re-link of IS_AT is quadratic (> 300 s in WASM). Here the
// rope is a list of 10 [x, y] pairs folded with reduce over the unit steps; knot 1 is the part 1 tail, knot 9
// the part 2 tail. The steps are cut into chunks of 500 so each chunk's trail is a short list (appending to a
// long list in reduce is quadratic), then the trails are flattened and counted once.
// Example 1 (day09.txt): 13 / 1. Example 2 (day09-2.txt): part 2 = 36.

CYPHER 25
LET steps = coll.flatten([l IN split($data, '\n') WHERE l <> '' |
  [i IN range(1, toInteger(split(l, ' ')[1])) | split(l, ' ')[0]]])
LET res = reduce(st = {rope: [i IN range(0, 9) | [0, 0]], t1: [], t9: []}, c IN range(0, size(steps) - 1, 500) |
  head([r IN [reduce(ch = {rope: st.rope, t1: [], t9: []}, d IN steps[c..c + 500] |
    head([nr IN [reduce(acc = [[st0 IN [ch.rope[0]] | [st0[0] + CASE d WHEN 'R' THEN 1 WHEN 'L' THEN -1 ELSE 0 END,
                                                     st0[1] + CASE d WHEN 'U' THEN 1 WHEN 'D' THEN -1 ELSE 0 END]][0]],
                         k IN ch.rope[1..] |
        acc + [CASE WHEN abs(acc[-1][0] - k[0]) <= 1 AND abs(acc[-1][1] - k[1]) <= 1 THEN k
                    ELSE [k[0] + sign(acc[-1][0] - k[0]), k[1] + sign(acc[-1][1] - k[1])] END])] |
      {rope: nr, t1: ch.t1 + [nr[1][0] * 1000000 + nr[1][1]], t9: ch.t9 + [nr[9][0] * 1000000 + nr[9][1]]}]))] |
    {rope: r.rope, t1: st.t1 + [r.t1], t9: st.t9 + [r.t9]}]))
RETURN size(coll.distinct(coll.flatten(res.t1))) AS part1, size(coll.distinct(coll.flatten(res.t9))) AS part2;
