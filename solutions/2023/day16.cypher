// Advent of Code 2023 - Day 16: The Floor Will Be Lava  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/16
// Rewrite (2025 style). The notebook builds a port graph and floods it from each edge port (EXISTS ->* or a :Lit
// loop): part 2 is 440 floods, far over 300 s on Relate. Here:
// 1. Beam states s = cell * 4 + direction (0 N, 1 E, 2 S, 3 W) in lists. Off the splitters a beam is deterministic,
//    so each state's chain end (a splitter cell, or the last cell before leaving the grid) is found by pointer
//    jumping (17 doublings of the next-state list). States sharing an end form one chain: a :Stop node holding
//    the chain's cells. A splitter stop links (:NEXT) to the chains its outgoing beams start.
// 2. Fixed-point loop: transitive closure (:REACH) from the ~400 distinct first stops of the 4 * 110 edge beams.
// 3. Energy of a start = distinct cells of the chains it reaches.

CREATE INDEX stop_id IF NOT EXISTS FOR (s:Stop) ON (s.id);

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE size(l) > 0]
LET H = size(lines)
LET W = size(lines[0])
LET n = H * W * 4
LET chars = split(string.join(lines, ''), '')
LET dr = [-1, 0, 1, 0]
LET dc = [0, 1, 0, -1]
LET nx0 = [s IN range(0, n - 1) |
  CASE WHEN chars[s / 4] IN ['-', '|'] THEN s ELSE
    head([o IN [CASE chars[s / 4] WHEN '.' THEN s % 4 WHEN '/' THEN [1, 0, 3, 2][s % 4] ELSE [3, 2, 1, 0][s % 4] END] |
      CASE WHEN (s / 4) / W + dr[o] < 0 OR (s / 4) / W + dr[o] >= H
             OR (s / 4) % W + dc[o] < 0 OR (s / 4) % W + dc[o] >= W THEN s
           ELSE ((s / 4) + dr[o] * W + dc[o]) * 4 + o END]) END]
LET ends = reduce(nx = nx0, k IN range(1, 17) | [i IN range(0, n - 1) | nx[nx[i]]])
LET pairs = [s IN range(0, n - 1) WHERE nx0[ends[s]] = ends[s] | [ends[s], s / 4]]
LET succ = [e IN range(0, n - 1) WHERE nx0[e] = e AND chars[e / 4] IN ['-', '|'] |
  [e, [o IN CASE WHEN (chars[e / 4] = '-') = (e % 2 = 1) THEN [e % 4] WHEN chars[e / 4] = '-' THEN [1, 3] ELSE [0, 2] END
       WHERE 0 <= (e / 4) / W + dr[o] < H AND 0 <= (e / 4) % W + dc[o] < W |
       ends[((e / 4) + dr[o] * W + dc[o]) * 4 + o]]]]
LET heads = [c IN range(0, W - 1) | c * 4 + 2] + [c IN range(0, W - 1) | ((H - 1) * W + c) * 4]
          + [r IN range(0, H - 1) | r * W * 4 + 1] + [r IN range(0, H - 1) | (r * W + W - 1) * 4 + 3]
CALL (pairs) {
  UNWIND pairs AS p
  WITH p[0] AS e, collect(DISTINCT p[1]) AS cells
  CREATE (:Stop {id: e, cells: cells})
}
CALL (succ) {
  UNWIND succ AS x
  MATCH (a:Stop {id: x[0]})
  UNWIND x[1] AS t
  MATCH (b:Stop {id: t})
  CREATE (a)-[:NEXT]->(b)
}
CALL (heads, ends) {
  UNWIND coll.distinct([h IN heads | ends[h]]) AS f
  MATCH (s:Stop {id: f})
  SET s:First
  CREATE (s)-[:REACH {k: 0}]->(s)
}
CALL (ends) {
  MATCH (s:Stop {id: ends[1]})
  SET s:Origin
}
RETURN size(pairs) AS states;

CYPHER 25
UNWIND range(1, 1_000_000) AS k
CALL (k) {
  MATCH (f:First)-[:REACH {k: k - 1}]->(:Stop)-[:NEXT]->(x:Stop)
  WITH DISTINCT f, x
  WHERE NOT EXISTS { (f)-[:REACH]->(x) }
  CREATE (f)-[:REACH {k: k}]->(x)
  WITH count(*) AS added
  RETURN CASE WHEN added = 0 THEN 1/0 ELSE added END AS added
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS st
FILTER st.committed
RETURN count(*) AS rounds;

MATCH (f:First)
CALL (f) {
  MATCH (f)-[:REACH]->(x:Stop)
  UNWIND x.cells AS c
  WITH count(DISTINCT c) AS energy
  SET f.energy = energy
} IN TRANSACTIONS OF 10 ROWS;

MATCH (f:First)
WITH max(f.energy) AS part2
MATCH (o:Origin)
RETURN o.energy AS part1, part2;
