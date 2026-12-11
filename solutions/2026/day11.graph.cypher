// Advent of Code 2026 - Day 11: Sprawling Warehouse (graph variant)
// https://adventofcode.com/2026/day/11
// $data = puzzle input. Statements end with ';' at end of line.
// Example: item 2026 (part 1 = 3545); 40 location IDs give item 2026 (part 2 = 40).
// The program is a chain of (:Ins {i, x}) nodes joined by [:NEXT], labelled :Add (acc = acc + x) or :Sub
// (acc = x - acc), and :IfLt / :IfGt {y} when a condition guards it. The software is the path from :First to :Last.
// Part 2 adds (:Seg {lo, hi, k}) nodes: k starting IDs land on each accumulator value from lo to hi.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l <> '']
UNWIND range(0, size(lines) - 1) AS i
LET t = split(lines[i], ' ')
CREATE (n:Ins {i: i, x: toInteger(CASE t[2] WHEN 'acc' THEN t[4] ELSE t[2] END)})
SET n:$(CASE t[2] WHEN 'acc' THEN 'Add' ELSE 'Sub' END)
FOREACH (y IN CASE WHEN size(t) > 5 THEN [toInteger(t[size(t) - 1])] ELSE [] END |
  SET n.y = y, n:$(CASE t[size(t) - 2] WHEN '<' THEN 'IfLt' ELSE 'IfGt' END));

CYPHER 25
CREATE INDEX ins_i IF NOT EXISTS FOR (n:Ins) ON (n.i);

CYPHER 25
MATCH (a:Ins), (b:Ins {i: a.i + 1})
CREATE (a)-[:NEXT]->(b);

CYPHER 25
MATCH (f:Ins) WHERE NOT EXISTS { (f)<-[:NEXT]-() } SET f:First
WITH count(*) AS one
MATCH (l:Ins) WHERE NOT EXISTS { (l)-[:NEXT]->() } SET l:Last;

// part 1: the item number flows along the path; each node either lets it through (its condition fails) or applies
// its instruction
CYPHER 25
MATCH p = (:First)-[:NEXT]->{0,500}(:Last)
RETURN reduce(a = 2026, n IN nodes(p) |
  CASE WHEN n:IfLt AND a >= n.y OR n:IfGt AND a <= n.y THEN a
       WHEN n:Add THEN a + n.x
       ELSE n.x - a END) AS part1;

// part 2: the location IDs are unbounded, so they are counted by value instead: each (:Seg {lo, hi, k}) node says
// that k starting IDs put the accumulator on each value from lo to hi. At first one segment covers -10^17..10^17,
// far beyond any reachable shift, with k = 1. One round per instruction, walking the chain: a segment that straddles
// the condition's threshold splits in two, the segments where the instruction runs move (shifted, or mirrored for
// :Sub), and since a moved segment can land on another one, the segments are rebuilt from their sorted ends
// (+k where one starts, -k past its end), merging neighbours with equal counts. About a hundred segments stay.
CYPHER 25
CREATE (:Seg {lo: -100000000000000000, hi: 100000000000000000, k: 1});

CYPHER 25
UNWIND range(0, 1000) AS round
CALL (round) {
  OPTIONAL MATCH (ins:Ins {i: round})
  WITH ins, CASE WHEN ins IS NULL THEN 1 / 0 ELSE 0 END AS go
  // split: the part where the instruction does not run becomes a new segment
  OPTIONAL MATCH (s:Seg)
    WHERE ins:IfLt AND s.lo < ins.y AND ins.y <= s.hi OR ins:IfGt AND s.lo <= ins.y AND ins.y < s.hi
  FOREACH (t IN CASE WHEN s IS NULL THEN [] ELSE [s] END |
    CREATE (:Seg {lo: CASE WHEN ins:IfLt THEN ins.y ELSE t.lo END,
                  hi: CASE WHEN ins:IfLt THEN t.hi ELSE ins.y END, k: t.k})
    SET t.lo = CASE WHEN ins:IfLt THEN t.lo ELSE ins.y + 1 END,
        t.hi = CASE WHEN ins:IfLt THEN ins.y - 1 ELSE t.hi END)
  WITH DISTINCT ins
  // move: every segment where the instruction runs
  OPTIONAL MATCH (s:Seg)
    WHERE NOT ins:IfLt AND NOT ins:IfGt OR ins:IfLt AND s.hi < ins.y OR ins:IfGt AND s.lo > ins.y
  FOREACH (t IN CASE WHEN s IS NULL THEN [] ELSE [s] END |
    SET t.lo = CASE WHEN ins:Sub THEN ins.x - t.hi ELSE t.lo + ins.x END,
        t.hi = CASE WHEN ins:Sub THEN ins.x - t.lo ELSE t.hi + ins.x END)
  WITH DISTINCT ins
  // rebuild: sweep the sorted segment ends
  MATCH (s:Seg)
  UNWIND [[s.lo, s.k], [s.hi + 1, -s.k]] AS e
  WITH collect(e) AS events, collect(DISTINCT s) AS old
  FOREACH (t IN old | DELETE t)
  WITH reduce(st = [0, null, []], e IN coll.sort(events) |
      [st[0] + e[1], e[0],
       CASE WHEN st[0] > 0 AND e[0] > st[1] THEN
         CASE WHEN size(st[2]) > 0 AND st[2][-1][1] = st[1] - 1 AND st[2][-1][2] = st[0]
              THEN st[2][..-1] + [[st[2][-1][0], e[0] - 1, st[0]]]
              ELSE st[2] + [[st[1], e[0] - 1, st[0]]] END
       ELSE st[2] END])[2] AS segs
  UNWIND segs AS g
  CREATE (:Seg {lo: g[0], hi: g[1], k: g[2]})
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// the final step function, in value order
CYPHER 25
MATCH (s:Seg)
WITH s ORDER BY s.lo
WITH collect(s) AS segs
UNWIND range(0, size(segs) - 2) AS i
WITH segs[i] AS a, segs[i + 1] AS b
CREATE (a)-[:THEN]->(b);

CYPHER 25
MATCH (s:Seg) WHERE s.lo <= 2026 AND 2026 <= s.hi
RETURN sum(s.k) AS part2;
