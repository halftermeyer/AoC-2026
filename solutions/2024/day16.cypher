// Advent of Code 2024 - Day 16: Reindeer Maze
// https://adventofcode.com/2024/day/16
// $data = puzzle input. Statements end with ';' at end of line.
// Graph: one (:S {id, cell}) per open cell and facing (id = cell * 4 + dir, dir 0 north, 1 east, 2 south, 3 west)
// and [:M {c}] moves: step forward (c = 1) or turn a quarter (c = 1000). Relate has no weighted shortest path, so
// both parts use a round-based label-correcting search (Bellman-Ford from the states changed in the last round,
// :F1 / :F2) in the fixed-point loop. d1 = cost from the start (facing east), d2 = cost to the end (any facing),
// computed on the reversed moves. Part 1 = best d1 at E; part 2 = cells with a state where d1 + d2 = part 1.
// Loop bound 100_000 (> number of states, the Bellman-Ford round bound): the rows left after BREAK of a
// 1_000_000 bound cost ~220 MB on native.

CREATE INDEX s_id IF NOT EXISTS FOR (s:S) ON (s.id);

CYPHER 25
LET g = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), '')]
LET W = size(g[0])
UNWIND range(0, size(g) - 1) AS y
UNWIND range(0, W - 1) AS x
WITH W, y, x, g[y][x] AS ch WHERE ch <> '#'
UNWIND range(0, 3) AS dir
CREATE (s:S {id: (y * W + x) * 4 + dir, cell: y * W + x, w: W})
SET s.d1 = CASE WHEN ch = 'S' AND dir = 1 THEN 0 END,
    s.d2 = CASE WHEN ch = 'E' THEN 0 END
FOREACH (z IN CASE WHEN ch = 'S' AND dir = 1 THEN [1] ELSE [] END | SET s:F1)
FOREACH (z IN CASE WHEN ch = 'E' THEN [1] ELSE [] END | SET s:F2, s:End)
RETURN count(*) AS states;

CYPHER 25
MATCH (a:S)
UNWIND [[(a.cell + CASE a.id % 4 WHEN 0 THEN -a.w WHEN 1 THEN 1 WHEN 2 THEN a.w ELSE -1 END) * 4 + a.id % 4, 1],
        [a.cell * 4 + (a.id + 1) % 4, 1000],
        [a.cell * 4 + (a.id + 3) % 4, 1000]] AS mv
MATCH (b:S {id: mv[0]})
CREATE (a)-[:M {c: mv[1]}]->(b)
RETURN count(*) AS moves;

CYPHER 25
UNWIND range(1, 100_000) AS i
CALL (i) {
  WITH i, CASE WHEN COUNT { (:F1) } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (a:F1)
  REMOVE a:F1
  WITH a
  MATCH (a)-[e:M]->(b:S)
  WITH b, min(a.d1 + e.c) AS nd
  WHERE b.d1 IS NULL OR nd < b.d1
  SET b.d1 = nd, b:F1
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
UNWIND range(1, 100_000) AS i
CALL (i) {
  WITH i, CASE WHEN COUNT { (:F2) } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (a:F2)
  REMOVE a:F2
  WITH a
  MATCH (b:S)-[e:M]->(a)
  WITH b, min(a.d2 + e.c) AS nd
  WHERE b.d2 IS NULL OR nd < b.d2
  SET b.d2 = nd, b:F2
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 1 and part 2
CYPHER 25
MATCH (e:End)
WITH min(e.d1) AS best
MATCH (s:S) WHERE s.d1 + s.d2 = best
RETURN best AS part1, count(DISTINCT s.cell) AS part2;
