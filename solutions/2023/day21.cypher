// Advent of Code 2023 - Day 21: Step Counter  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/21
// Example: 6 steps instead of 64 ($steps). The notebook solves part 1 only.
// Part 2 (new): BFS on the infinite tiling, one frontier per distance (the grid is bipartite, so the next
// frontier = neighbours of this one minus the previous one: dedup and difference by one coll.sort with tagged
// keys). Reachable in s steps = cells at distance <= s with the parity of s. Real input: the counts at
// s0 = steps2 mod 131, s0 + 131 and s0 + 262 fit a quadratic in the number of whole tiles; example: plain BFS
// to $steps2 (500 steps: 167004 on the puzzle page).
// @example-params {steps: 6, steps2: 500}
// @params {steps: 64, steps2: 26501365}
// Port: the notebook builds the grid in networkx (nodes id = 1000 * i + j with labels Source / Free / Rock,
// EAST / WEST / SOUTH / NORTH edges both ways), loads it into GDS (gds.graph.networkx.load), filters out the
// rocks (gds.graph.filter) and exports the result to a new database (gds.graph.export). Here the filtered graph
// is created directly in Cypher: the same nodes (rocks left out, plus a :Slot label for the id index) and
// relationships. apoc.coll.union ->
// coll.distinct(list + [i + 1]). The step loop and the answer query are unchanged.

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS j
UNWIND range(0, size(lines[j]) - 1) AS i
WITH i, j, substring(lines[j], i, 1) AS sym
WHERE sym <> '#'
CREATE (n:Slot {id: 1000 * i + j, i: i, j: j})
SET n:$({S: 'Source', `.`: 'Free'}[sym]);

CREATE INDEX slot_id IF NOT EXISTS FOR (n:Slot) ON (n.id);

MATCH (a:Slot), (b:Slot {id: a.id + 1000})
CREATE (a)-[:EAST]->(b), (b)-[:WEST]->(a);

MATCH (a:Slot), (b:Slot {id: a.id + 1})
CREATE (a)-[:SOUTH]->(b), (b)-[:NORTH]->(a);

MATCH (n) SET n.available_at_step = [], n:Point;

MATCH (n:Source) SET n.available_at_step = [0];

CREATE INDEX point_available_at_step IF NOT EXISTS FOR (n:Point) ON (n.available_at_step);

UNWIND range(0,$steps-1) AS i
CALL {
    WITH i
    MATCH (p:Point WHERE i IN p.available_at_step)-->(neigh)
    SET neigh.available_at_step = coll.distinct(neigh.available_at_step + [i+1])
} IN TRANSACTIONS OF 1 ROWS;

MATCH (n:Point)
WHERE $steps in n.available_at_step
RETURN count(n) AS part1;

// Part 2
CYPHER 25
LET lines = [l IN split($data, '\n') WHERE size(l) > 0]
LET W = size(lines)
LET open = [l IN lines | [c IN split(l, '') | c <> '#']]
LET sy = [j IN range(0, W - 1) WHERE lines[j] CONTAINS 'S'][0]
LET sx = size(split(lines[sy], 'S')[0])
LET K = 100000
LET OFF = 20000
LET M = CASE WHEN $steps2 <= 1000 THEN $steps2 ELSE $steps2 % W + 2 * W END
LET dirs = [K, -K, 1, -1]
LET bfs = reduce(st = {prev: [], cur: [(sx + OFF) * K + sy + OFF], cnt: [1]}, d IN range(1, M) |
  reduce(z = null, cands IN [[c IN coll.distinct([i IN range(0, 4 * size(st.cur) - 1) | st.cur[i / 4] + dirs[i % 4]])
      WHERE open[((c % K - OFF) % W + W) % W][((c / K - OFF) % W + W) % W]]] |
    reduce(z2 = null, m IN [coll.sort([c IN cands | 2 * c] + [p IN st.prev | 2 * p + 1])] |
      reduce(z3 = null, nxt IN [[i IN range(0, size(m) - 1) WHERE m[i] % 2 = 0 AND (i = size(m) - 1 OR m[i + 1] <> m[i] + 1) | m[i] / 2]] |
        {prev: st.cur, cur: nxt, cnt: st.cnt + [size(nxt)]}))))
LET reach = [s IN range(0, M) | reduce(a = 0, d IN range(0, s) | a + CASE WHEN d % 2 = s % 2 THEN bfs.cnt[d] ELSE 0 END)]
LET n = $steps2 / W
LET a0 = reach[$steps2 % W]
LET a1 = reach[$steps2 % W + W]
LET a2 = reach[$steps2 % W + 2 * W]
RETURN CASE WHEN $steps2 <= 1000 THEN reach[$steps2]
  ELSE a0 + n * (a1 - a0) + n * (n - 1) / 2 * (a2 - 2 * a1 + a0) END AS part2;
