// Advent of Code 2026 - Day 9: Peaceful Parlor (graph variant)
// https://adventofcode.com/2026/day/9
// $data = puzzle input. Statements end with ';' at end of line.
// Each trace tile is a (:Tile {cand}) node holding the shapes it can still be, with an [:ADJ {d, back}] relationship
// in each of the 4 directions: to the neighbouring tile, or to a single (:Void) node standing for the board edge
// and the obstructions (neither ever connects). A fixed-point loop narrows the candidates (the rule is explained in
// day09.cypher) until a round changes nothing.

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE l <> '']
UNWIND range(0, size(rows) - 1) AS r
UNWIND range(0, size(rows[0]) - 1) AS c
WITH r, c, split(rows[r], '')[c] AS ch WHERE ch <> '#'
CREATE (:Tile {i: r * 1000 + c, r: r, c: c,
               cand: CASE ch WHEN '.' THEN ['|', '-', 'F', '7', 'L', 'J'] ELSE [ch] END});

CYPHER 25
CREATE (:Void);

CYPHER 25
CREATE INDEX tile_i IF NOT EXISTS FOR (t:Tile) ON (t.i);

CYPHER 25
MATCH (t:Tile), (v:Void)
UNWIND [['N', 'S', -1, 0], ['E', 'W', 0, 1], ['S', 'N', 1, 0], ['W', 'E', 0, -1]] AS dir
OPTIONAL MATCH (n:Tile {i: (t.r + dir[2]) * 1000 + t.c + dir[3]})
  WHERE t.r + dir[2] >= 0 AND t.c + dir[3] >= 0
WITH t, dir, coalesce(n, v) AS n
CREATE (t)-[:ADJ {d: dir[0], back: dir[1]}]->(n);

// one round: every undecided tile keeps the shapes all 4 neighbours (as they were at the start of the round) agree
// with; the loop stops (1 / 0, rolled back) when no tile changed
CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  LET links = {`|`: 'NS', `-`: 'EW', F: 'SE', `7`: 'SW', L: 'NE', J: 'NW'}
  MATCH (t:Tile)-[a:ADJ]->(n) WHERE size(t.cand) > 1
  WITH t, links, collect([a.d, a.back, n.cand, n:Void]) AS around
  WITH t, [s IN t.cand WHERE all(x IN around WHERE
      CASE WHEN links[s] CONTAINS x[0] THEN any(y IN coalesce(x[2], []) WHERE links[y] CONTAINS x[1])
           ELSE x[3] OR any(y IN x[2] WHERE NOT links[y] CONTAINS x[1]) END)] AS keep
  WHERE size(keep) < size(t.cand)
  WITH collect([t, keep]) AS changes
  WITH changes, CASE size(changes) WHEN 0 THEN 1 / 0 ELSE 0 END AS go
  UNWIND changes AS ch
  WITH ch[0] AS t, ch[1] AS keep
  SET t.cand = keep
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 1
CYPHER 25
LET costs = {`|`: 2, `-`: 3, F: 5, `7`: 7, L: 11, J: 13}
MATCH (t:Tile) WHERE size(t.cand) = 1
RETURN sum(costs[t.cand[0]] * (1 + t.r + 1000 * t.c)) AS part1;

// part 2: the single loop (the two rules and the pointer doubling are explained in day09.cypher). Each tile gets
// x, its rank (0 .. tiles - 1), e, its 4 edges in the order N E S W (1 connected, 0 not, -1 unknown; part 1's deduced
// shapes count as known) and nb, the ranks of its 4 neighbours (-1: none). A (:State {mode}) node drives one
// fixed-point loop: 'degree' rounds while they decide edges, then one 'loop' round, back to 'degree'. The loop round
// reads every tile's edges, runs the pointer doubling on the half-edges in memory, and writes only the edges it cuts:
// writing the pointers to the tiles each doubling (~1M property writes) takes over 1 GB on Relate 1.5.0 (FEEDBACK
// 4.4). Writes go through UNWIND ... SET: FOREACH (x IN list | SET ...) is quadratic in the list size on Relate
// 1.5.0 (FEEDBACK 3.13): 30 s for the 19,000 tiles of one round, against 0.1 s.
CYPHER 25
MATCH (t:Tile)
WITH t ORDER BY t.i
WITH collect(t) AS tiles
UNWIND range(0, size(tiles) - 1) AS x
WITH tiles[x] AS t, x
SET t.x = x;

CYPHER 25
LET links = {`|`: 'NS', `-`: 'EW', F: 'SE', `7`: 'SW', L: 'NE', J: 'NW'}
MATCH (t:Tile)-[a:ADJ]->(u)
WITH t, links, collect([a.d, u.x, u.cand, u:Void, a.back]) AS around
SET t.nb = [d IN ['N', 'E', 'S', 'W'] | head([x IN around WHERE x[0] = d | CASE WHEN x[3] THEN -1 ELSE x[1] END])],
    t.e = [d IN ['N', 'E', 'S', 'W'] | head([x IN around WHERE x[0] = d |
      CASE WHEN x[3] THEN 0
           WHEN size(t.cand) = 1 THEN CASE WHEN links[t.cand[0]] CONTAINS d THEN 1 ELSE 0 END
           WHEN size(x[2]) = 1 THEN CASE WHEN links[x[2][0]] CONTAINS x[4] THEN 1 ELSE 0 END
           ELSE -1 END])];

CYPHER 25
CREATE INDEX tile_x IF NOT EXISTS FOR (t:Tile) ON (t.x);

CYPHER 25
CREATE (:State {mode: 'degree'});

CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  MATCH (st:State)
  WITH st, CASE WHEN COUNT { (t:Tile) WHERE -1 IN t.e } = 0 THEN 1 / 0 ELSE 0 END AS go
  // degree round: both sides of an edge see the same two tiles, so they decide alike
  CALL (st) {
    WITH st WHERE st.mode = 'degree'
    WITH st, COLLECT {
      MATCH (t:Tile)-[:ADJ]->(u:Tile) WHERE -1 IN t.e
      WITH t, u, [k IN range(0, 3) WHERE t.nb[k] = u.x][0] AS k
      WHERE t.e[k] = -1
      WITH t, k, size([x IN t.e WHERE x = 1]) AS tOn, size([x IN t.e WHERE x = -1]) AS tUnk,
           size([x IN u.e WHERE x = 1]) AS uOn, size([x IN u.e WHERE x = -1]) AS uUnk
      WITH t, k, CASE WHEN tOn = 2 OR uOn = 2 THEN 0 WHEN tOn + tUnk = 2 OR uOn + uUnk = 2 THEN 1 ELSE -1 END AS v
      WHERE v <> -1
      WITH t, collect([k, v]) AS decided
      RETURN [t, decided]
    } AS changes
    SET st.mode = CASE size(changes) WHEN 0 THEN 'loop' ELSE 'degree' END
    WITH changes UNWIND changes AS c
    WITH c[0] AS t, c[1] AS decided
    SET t.e = [k IN range(0, 3) | coalesce(head([x IN decided WHERE x[0] = k | x[1]]), t.e[k])]
  }
  // loop round: half-edge h = x * 4 + d continues as the half-edge leaving the next tile by its other connection
  // (itself at a path end); 15 doublings give each one the end of its path. A path end (one connection) whose far
  // end is a neighbour over an unknown edge cuts that edge, unless it would close the full loop.
  CALL (st) {
    WITH st WHERE st.mode = 'loop'
    WITH st, COLLECT { MATCH (t:Tile) WITH t ORDER BY t.x RETURN [t.e, t.nb] } AS tiles
    WITH st, [p IN tiles | p[0]] AS e, [p IN tiles | p[1]] AS nb, size(tiles) AS n
    WITH st, e, nb, n, reduce(j = [h IN range(0, 4 * n - 1) |
        CASE WHEN e[h / 4][h % 4] <> 1 THEN h ELSE
          reduce(r = null, y IN [nb[h / 4][h % 4]] |
            coalesce(head([d IN range(0, 3) WHERE d <> (h % 4 + 2) % 4 AND e[y][d] = 1 | y * 4 + d]), h))
        END], k IN range(1, 15) | [h IN range(0, 4 * n - 1) | j[j[h]]]) AS jump
    WITH st, CASE WHEN reduce(s = 0, x IN e | s + size([v IN x WHERE v = 1])) / 2 + 1 = n THEN [] ELSE
      [x IN range(0, n - 1) WHERE size([v IN e[x] WHERE v = 1]) = 1 AND -1 IN e[x] |
        reduce(r = null, t IN [jump[x * 4 + head([k IN range(0, 3) WHERE e[x][k] = 1])]] |
          [x, [k IN range(0, 3) WHERE e[x][k] = -1 AND nb[x][k] = nb[t / 4][t % 4]]])] END AS cuts
    WITH st, [c IN cuts WHERE size(c[1]) > 0] AS cuts
    // a loop round that cuts nothing means the rules are stuck: stop
    WITH st, cuts, CASE size(cuts) WHEN 0 THEN 1 / 0 ELSE 0 END AS stuck
    SET st.mode = 'degree'
    WITH cuts UNWIND cuts AS c
    MATCH (a:Tile {x: c[0]})
    SET a.e = [k IN range(0, 3) | CASE WHEN k IN c[1] THEN 0 ELSE a.e[k] END]
  }
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
LET costs = {NS: 2, EW: 3, ES: 5, SW: 7, NE: 11, NW: 13}
MATCH (t:Tile)
WITH t, costs, reduce(s = '', k IN range(0, 3) | s + CASE WHEN t.e[k] = 1 THEN ['N', 'E', 'S', 'W'][k] ELSE '' END) AS shape
RETURN sum(costs[shape] * (1 + t.r + 1000 * t.c)) AS part2;
