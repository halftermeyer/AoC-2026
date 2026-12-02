// Advent of Code 2023 - Day 22: Sand Slabs
// https://adventofcode.com/2023/day/22
// No graph. Bricks sorted by bottom z fall one by one onto a height map of the (x, y) cells, which also keeps the
// brick on top of each cell; a brick's supporters are the top bricks of its cells at the maximum height (-1 is the
// ground). Part 1: bricks that are no brick's only supporter. Part 2: brick j falls when brick b is removed iff b
// dominates j in the support DAG (every path from the ground to j goes through b). Bricks settle in topological
// order, so each one's dominator chain is the common prefix of its supporters' chains plus itself; the answer is
// the sum of the chain lengths minus the ground and the brick itself.

CYPHER 25
UNWIND split($data, '\n') AS line
LET b = [v IN split(replace(line, '~', ','), ',') | toInteger(v)]
ORDER BY b[2]
WITH collect(b) AS bricks
LET d = coll.max([b IN bricks | b[4]]) + 1, w = coll.max([b IN bricks | b[3]]) + 1
LET st = reduce(st = {h: [i IN range(0, w * d - 1) | 0], t: [i IN range(0, w * d - 1) | -1], sup: [], chains: []},
                k IN range(0, size(bricks) - 1) |
  reduce(s2 = st, cells IN [[x IN range(bricks[k][0], bricks[k][3]) | [y IN range(bricks[k][1], bricks[k][4]) | x * d + y]]] |
    reduce(s3 = s2, cs IN [coll.flatten(cells)] |
      reduce(s4 = s3, m IN [coll.max([c IN cs | s3.h[c]])] |
        reduce(s5 = s4, sup IN [coll.distinct([c IN cs WHERE s4.h[c] = m | s4.t[c]])] |
          {h: [i IN range(0, w * d - 1) | CASE WHEN i IN cs THEN m + bricks[k][5] - bricks[k][2] + 1 ELSE s5.h[i] END],
           t: [i IN range(0, w * d - 1) | CASE WHEN i IN cs THEN k ELSE s5.t[i] END],
           sup: s5.sup + [sup],
           chains: s5.chains + [
             reduce(cp = CASE WHEN sup[0] = -1 THEN [-1] ELSE s5.chains[sup[0]] END, sp IN sup[1..] |
               cp[..size([i IN range(0, coll.min([size(cp), size(s5.chains[sp])]) - 1) WHERE cp[i] = s5.chains[sp][i]])])
             + [k]]})))))
RETURN size(bricks) - size(coll.distinct([s IN st.sup WHERE size(s) = 1 AND s[0] >= 0 | s[0]])) AS part1,
       reduce(t = 0, c IN st.chains | t + size(c) - 2) AS part2;
