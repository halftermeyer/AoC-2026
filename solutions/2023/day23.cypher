// Advent of Code 2023 - Day 23: A Long Walk  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/23
// Rewrite (2025 style). The notebook walks the cell graph with VISIT self-loops (trail semantics = simple paths);
// on Relate the real input needs corridors of up to 980 hops (over the WASM cap) and part 2 holds its ~1.26M
// Source -> Target matches in memory (killed at 1.5 GB). Here:
// 1. Corridors are contracted in lists: a state is (cell, direction), the next state is the only way on (slopes
//    obeyed in part 1), and 17 pointer-jumping rounds give each state its junction and distance. Junctions
//    (~36) become :J nodes, one set per part, their roads packed in an integer list (target * 100000 + length).
// 2. Longest simple path = layered DP over (junction, visited set): the visited set is an integer bitmask
//    (bit test with / and %), each round extends every path by one road and keeps the longest per (junction, mask).
//    Pruning: the junction next to the target must go to the target; in part 2 the junction graph is a grid
//    and a road between two border junctions (degree <= 3) is only taken away from the start (going back along
//    the border walls off the rest of the grid). Without it, part 2 has 11M states instead of 2.6M.

CREATE INDEX j_id IF NOT EXISTS FOR (j:J) ON (j.id);

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE size(l) > 0]
LET H = size(lines)
LET W = size(lines[0])
LET N = H * W
LET g = split(string.join(lines, ''), '')
LET dr = [-1, 0, 1, 0]
LET dc = [0, 1, 0, -1]
LET arrow = ['^', '>', 'v', '<']
LET nbr = [cell IN range(0, N - 1) | [o IN range(0, 3) |
  CASE WHEN g[cell] <> '#' AND 0 <= cell / W + dr[o] < H AND 0 <= cell % W + dc[o] < W
        AND g[cell + dr[o] * W + dc[o]] <> '#' THEN cell + dr[o] * W + dc[o] ELSE -1 END]]
LET isJ = [cell IN range(0, N - 1) |
  g[cell] <> '#' AND (cell < W OR cell >= N - W OR size([x IN nbr[cell] WHERE x >= 0]) >= 3)]
LET jcells = [cell IN range(0, N - 1) WHERE isJ[cell]]
LET DEAD = 4 * N
LET edges = [p IN [1, 2] |
  head([jump IN [reduce(e = [s IN range(0, DEAD) |
      CASE WHEN s = DEAD OR g[s / 4] = '#' THEN DEAD * 32768
           WHEN isJ[s / 4] THEN s * 32768
           ELSE coalesce(head([o IN range(0, 3) WHERE o <> (s % 4 + 2) % 4 AND nbr[s / 4][o] >= 0
                  AND (p = 2 OR ((g[s / 4] = '.' OR g[s / 4] = arrow[o]) AND g[nbr[s / 4][o]] <> arrow[(o + 2) % 4])) |
                  (nbr[s / 4][o] * 4 + o) * 32768 + 1]), DEAD * 32768) END],
      rk IN range(1, 17) |
      [i IN range(0, DEAD) | head([t IN [e[i] / 32768] |
        (e[t] / 32768) * 32768 + coll.min([e[i] % 32768 + e[t] % 32768, 32767])])])] |
    [x IN coll.flatten([ci IN range(0, size(jcells) - 1) |
       [o IN range(0, 3) WHERE nbr[jcells[ci]][o] >= 0
          AND (p = 2 OR ((g[jcells[ci]] = '.' OR g[jcells[ci]] = arrow[o])
                         AND g[nbr[jcells[ci]][o]] <> arrow[(o + 2) % 4])) |
        head([f IN [jump[nbr[jcells[ci]][o] * 4 + o]] | [ci, f / 32768, 1 + f % 32768]])]])
     WHERE x[1] <> DEAD AND x[1] / 4 <> jcells[x[0]] | [x[0], coll.indexOf(jcells, x[1] / 4), x[2]]]])]
LET n = size(jcells)
WITH edges, n, n - 1 AS tgt
LET e2 = edges[1]
LET deg = [u IN range(0, n - 1) | size(coll.distinct([x IN e2 WHERE x[0] = u | x[1]]))]
LET tnbr = [x IN e2 WHERE x[1] = tgt | x[0]]
LET hop = reduce(h = [u IN range(0, n - 1) | CASE u WHEN 0 THEN 0 ELSE 1000 END], it IN range(1, n) |
  [u IN range(0, n - 1) | coll.min([h[u]] + [x IN e2 WHERE x[1] = u | h[x[0]] + 1])])
UNWIND [1, 2] AS part
UNWIND range(0, n - 1) AS u
CREATE (:J {id: part * 100 + u, part: part, tgt: u = tgt, best: 0,
  out: [x IN edges[part - 1] WHERE x[0] = u AND (NOT u IN tnbr OR x[1] = tgt)
          AND (part = 1 OR NOT (deg[u] <= 3 AND deg[x[1]] <= 3 AND hop[x[1]] < hop[u])) | x[1] * 100000 + x[2]],
  layer: CASE u WHEN 0 THEN [16384] ELSE [] END, round: CASE u WHEN 0 THEN 0 ELSE -1 END})
RETURN count(*) AS junction_nodes;

CYPHER 25
UNWIND range(1, 1_000_000) AS k
CALL (k) {
  WITH k, CASE WHEN COUNT { (j:J) WHERE j.round = k - 1 } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (j:J) WHERE j.round = k - 1
  UNWIND j.layer AS st
  WITH k, j, st / 16384 AS mask, st % 16384 AS len
  UNWIND j.out AS e
  WITH k, j.part * 100 + e / 100000 AS vid, mask, len + e % 100000 AS l2, toInteger(2 ^ (e / 100000)) AS bit
  WHERE (mask / bit) % 2 = 0
  WITH k, vid, mask + bit AS mask2, l2
  WITH k, vid, mask2, max(l2) AS l2
  WITH k, vid, collect(mask2 * 16384 + l2) AS lay
  MATCH (x:J {id: vid})
  SET x.layer = lay, x.round = k, x.best = coll.max([x.best] + [l IN lay | l % 16384])
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS st
FILTER st.committed
RETURN count(*) AS rounds;

MATCH (t:J {tgt: true})
WITH t.part AS part, t.best AS best ORDER BY part
WITH collect(best) AS bests
RETURN bests[0] AS part1, bests[1] AS part2;
