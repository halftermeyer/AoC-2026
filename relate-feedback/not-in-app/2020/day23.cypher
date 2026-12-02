// Advent of Code 2020 - Day 23: Crab Cups
// https://adventofcode.com/2020/day/23
// $data = puzzle input. Statements end with ';' at end of line.
// Example "389125467": part 1 = 67384529 (100 moves; 92658374 after 10), part 2 = 149245887792.
// @params {moves1: 100, cups: 1000000, moves2: 10000000}
// @example-params {moves1: 100, cups: 1000000, moves2: 10000000}
//
// NOT IN APP: part 1 runs on both engines; part 2 (1,000,000 cups, 10,000,000 moves) cannot fit Relate's limits.
// Part 2 needs a "next cup" table of 1M entries with 3 writes per move.
// - As a list (reduce), every write copies the 1M-element list: 30M copies of 1M integers.
// - As (:Cup {id, next}) nodes (statements 3-6 below, correct on the example with small cups / moves2), each
//   move must see the previous move's writes, so it needs one subquery pass per move: 10M passes, 10x the
//   1,000,000 nested-evaluation budget per statement. A single UNWIND + MATCH + SET without CALL reads all
//   rows before writing (as in Neo4j), so the moves do not chain.
// - Measured (native): 100,000 cups + 100,000 moves = 5.5 s (55 us per move) and 254 MB RSS; 1M cups would
//   need ~2.5 GB and 10M moves ~550 s, past the 1.5 GB / 300 s run limits even without the budget.

// part 1: the circle as a list with the current cup first; one reduce step per move
CYPHER 25
LET labels = [x IN split(trim($data), '') | toInteger(x)]
LET n = size(labels)
LET fin = reduce(l = labels, m IN range(1, $moves1) |
  // destination: the first label below the current one (wrapping) that was not picked up
  head([dest IN [k IN range(1, 4) | (l[0] - k - 1 + n) % n + 1] WHERE NOT dest IN l[1..4] |
    // circle without the 3 picked cups, picked cups inserted after dest, then rotated by one
    [r IN [[l[0]] + l[4..]] |
      [x IN r[..coll.indexOf(r, dest) + 1] + l[1..4] + r[coll.indexOf(r, dest) + 1..] |
        x][1..] + [l[0]]][0]]))
LET i1 = coll.indexOf(fin, 1)
RETURN string.join([x IN fin[i1 + 1..] + fin[..i1] | toString(x)], '') AS part1;

// part 2: linked list of cup nodes, one CALL pass per move (exceeds the nested-evaluation budget at 10M moves)
CYPHER 25
CREATE INDEX cup_id IF NOT EXISTS FOR (c:Cup) ON (c.id);

CYPHER 25
LET labels = [x IN split(trim($data), '') | toInteger(x)]
LET order = labels + range(size(labels) + 1, $cups)
UNWIND range(0, $cups - 1) AS i
CALL (i, order) {
  CREATE (:Cup {id: order[i], next: order[(i + 1) % $cups]})
} IN TRANSACTIONS OF 10000 ROWS;

CYPHER 25
CREATE (:Game {cur: toInteger(left(trim($data), 1))});

CYPHER 25
UNWIND range(1, $moves2) AS m
CALL (m) {
  MATCH (g:Game)
  MATCH (c:Cup {id: g.cur})
  MATCH (a:Cup {id: c.next})
  MATCH (b:Cup {id: a.next})
  MATCH (d:Cup {id: b.next})
  LET dest = head([x IN [k IN range(1, 4) | (c.id - k - 1 + $cups) % $cups + 1] WHERE NOT x IN [a.id, b.id, d.id]])
  MATCH (t:Cup {id: dest})
  LET dn = d.next, tn = t.next, aid = a.id
  SET c.next = dn, d.next = tn, t.next = aid, g.cur = dn
} IN TRANSACTIONS OF 1000 ROWS;

CYPHER 25
MATCH (one:Cup {id: 1}) MATCH (x:Cup {id: one.next}) MATCH (y:Cup {id: x.next})
RETURN x.id * y.id AS part2;
