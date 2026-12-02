// Advent of Code 2023 - Day 17: Clumsy Crucible  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/17
// Rewrite (2025 style). The notebook's port graph (Blocks, 8-44 Ports each, STEP per speed) reaches ~1.4 GB on
// Relate before the search starts. Here a state is (cell, axis of the last run): one :State node per cell and
// axis (~40k), its moves (turn, then 1-3 or 4-10 cells) packed in an integer list (target id * 1000 + heat loss,
// from row / column prefix sums). gds.shortestPath.dijkstra.stream -> Dial's algorithm in the fixed-point loop:
// round d relaxes the states at distance d (index seek on dist), until an end state is settled.

CREATE INDEX state_id IF NOT EXISTS FOR (s:State) ON (s.id);

CREATE INDEX state_dist1 IF NOT EXISTS FOR (s:State) ON (s.dist1);

CREATE INDEX state_dist2 IF NOT EXISTS FOR (s:State) ON (s.dist2);

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE size(l) > 0]
LET H = size(lines)
LET W = size(lines[0])
LET heat = [l IN lines | [ch IN split(l, '') | toInteger(ch)]]
LET rowPre = [row IN heat | reduce(acc = [0], x IN row | acc + [acc[-1] + x])]
LET colPre = [c IN range(0, W - 1) | reduce(acc = [0], r IN range(0, H - 1) | acc + [acc[-1] + heat[r][c]])]
UNWIND range(0, H * W - 1) AS cell
UNWIND [0, 1] AS a
WITH H, W, rowPre, colPre, cell / W AS r, cell % W AS c, a
WITH H, W, r, c, a, [b IN [[1, 3], [4, 10]] |
  coll.flatten([s IN [-1, 1] | [k IN range(b[0], b[1]) WHERE
    CASE a WHEN 0 THEN 0 <= r + s * k < H ELSE 0 <= c + s * k < W END |
    CASE a WHEN 0 THEN ((r + s * k) * W + c) * 2 + 1 ELSE (r * W + c + s * k) * 2 END * 1000 +
    CASE a WHEN 0 THEN CASE s WHEN 1 THEN colPre[c][r + k + 1] - colPre[c][r + 1] ELSE colPre[c][r] - colPre[c][r - k] END
           ELSE CASE s WHEN 1 THEN rowPre[r][c + k + 1] - rowPre[r][c + 1] ELSE rowPre[r][c] - rowPre[r][c - k] END END
  ]])] AS nb
CREATE (st:State {id: (r * W + c) * 2 + a, nb1: nb[0], nb2: nb[1]})
SET st.dist1 = CASE WHEN r = 0 AND c = 0 THEN 0 END,
    st.dist2 = CASE WHEN r = 0 AND c = 0 THEN 0 END
FOREACH (x IN CASE WHEN r = H - 1 AND c = W - 1 THEN [1] ELSE [] END | SET st:End)
RETURN count(*) AS states;

// Dial's algorithm: round d settles the states at distance d (all costs >= 1)
CYPHER 25
UNWIND range(0, 1_000_000) AS d
CALL (d) {
  MATCH (e:End)
  WITH d, min(e.dist1) AS best
  WITH d, CASE WHEN best IS NOT NULL AND best < d THEN 1 / 0 ELSE 0 END AS go
  MATCH (a:State {dist1: d})
  UNWIND a.nb1 AS nb
  WITH d + nb % 1000 AS nd, nb / 1000 AS tid
  MATCH (b:State {id: tid})
  WITH b, min(nd) AS nd
  WHERE b.dist1 IS NULL OR nd < b.dist1
  SET b.dist1 = nd
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

MATCH (e:End)
RETURN min(e.dist1) AS part1;

CYPHER 25
UNWIND range(0, 1_000_000) AS d
CALL (d) {
  MATCH (e:End)
  WITH d, min(e.dist2) AS best
  WITH d, CASE WHEN best IS NOT NULL AND best < d THEN 1 / 0 ELSE 0 END AS go
  MATCH (a:State {dist2: d})
  UNWIND a.nb2 AS nb
  WITH d + nb % 1000 AS nd, nb / 1000 AS tid
  MATCH (b:State {id: tid})
  WITH b, min(nd) AS nd
  WHERE b.dist2 IS NULL OR nd < b.dist2
  SET b.dist2 = nd
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

MATCH (e:End)
RETURN min(e.dist2) AS part2;
