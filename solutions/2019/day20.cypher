// Advent of Code 2019 - Day 20: Donut Maze
// https://adventofcode.com/2019/day/20
// The open tiles next to a label are the portal tiles (:P, outer when near the map border). One BFS per portal
// tile (frontier lists) gives the walking distances between portal tiles: (:P)-[:W {d}]->(:P); tiles with the
// same label are joined by [:W {d: 1}] warps. Part 1: Bellman-Ford-like fixed-point rounds from AA (only the
// nodes improved in the previous round relax their edges; one round per transaction, 1/0 stops the loop).
// Part 2: the same graph copied on levels 0..L (:S, L = 3 x number of portal tiles; AA and ZZ only on level 0),
// inner warps going one level down, outer ones one level up, and the same fixed point. The cap L is checked:
// part2 is null if a node of level L was reached in fewer steps than the answer (a deeper path could be shorter).

CREATE INDEX p_id IF NOT EXISTS FOR (p:P) ON (p.id);
CREATE INDEX s_k IF NOT EXISTS FOR (s:S) ON (s.k);

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '']
LET W = coll.max([l IN lines | size(l)])
LET H = size(lines)
LET g = coll.flatten([l IN lines | split(l, '') + [x IN range(1, W - size(l)) | ' ']], 1)
LET ports = coll.flatten([i IN range(0, H * W - 1) WHERE g[i] = '.' |
  [d IN [-W, W, -1, 1] WHERE g[i + d] >= 'A' AND g[i + d] <= 'Z' |
    [i, CASE WHEN d < 0 THEN g[i + 2 * d] + g[i + d] ELSE g[i + d] + g[i + 2 * d] END,
     i / W <= 2 OR i % W <= 2 OR i / W >= H - 3 OR i % W >= W - 3]]], 1)
LET cells = [p IN ports | p[0]]
UNWIND range(0, size(ports) - 1) AS id
LET found = reduce(b = {prev: [], front: [cells[id]], d: 0, found: []}, _ IN range(1, H * W) |
  CASE WHEN size(b.front) = 0 THEN b ELSE
  {prev: b.front, d: b.d + 1,
   found: b.found + [c IN b.front WHERE c IN cells AND c <> cells[id] | [coll.indexOf(cells, c), b.d]],
   front: coll.distinct(coll.flatten([c IN b.front | [nb IN [c - W, c + W, c - 1, c + 1]
            WHERE g[nb] = '.' AND NOT nb IN b.front AND NOT nb IN b.prev]], 1))} END).found
CREATE (:P {id: id, label: ports[id][1], outer: ports[id][2], wd: coll.flatten(found, 1)});

MATCH (a:P)
UNWIND range(0, size(a.wd) / 2 - 1) AS j
MATCH (b:P {id: a.wd[2 * j]})
CREATE (a)-[:W {d: a.wd[2 * j + 1]}]->(b);

MATCH (a:P), (b:P) WHERE a.label = b.label AND a.id <> b.id
CREATE (a)-[:W {d: 1, warp: true}]->(b);

MATCH (s:P {label: 'AA'}) SET s.dist = 0, s.act = true;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  OPTIONAL MATCH (a:P WHERE a.act)-[r:W]->(b:P)
  WITH b, min(a.dist + r.d) AS nd
  WHERE b IS NOT NULL AND (b.dist IS NULL OR nd < b.dist)
  SET b.dist = nd, b.nxt = true
  WITH count(*) AS n
  MATCH (x:P) SET x.act = coalesce(x.nxt, false), x.nxt = false
  WITH n, count(*) AS _
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
RETURN count(*);

// part 2: levels 0..L, node key k = level * 1000 + id
MATCH (p:P) WITH collect(p) AS ps, 3 * count(p) AS L
UNWIND range(0, L) AS lvl
UNWIND ps AS p
WITH p, lvl, L WHERE lvl = 0 OR NOT p.label IN ['AA', 'ZZ']
CREATE (:S {k: lvl * 1000 + p.id, id: p.id, lvl: lvl, top: L, label: p.label});

MATCH (a:P)-[r:W WHERE r.warp IS NULL]->(b:P)
MATCH (x:S {id: a.id})
MATCH (y:S {k: x.lvl * 1000 + b.id})
CREATE (x)-[:E {d: r.d}]->(y);

MATCH (a:P)-[r:W WHERE r.warp]->(b:P)
MATCH (x:S {id: a.id})
MATCH (y:S {k: (x.lvl + CASE WHEN a.outer THEN -1 ELSE 1 END) * 1000 + b.id})
CREATE (x)-[:E {d: 1}]->(y);

MATCH (s:S {label: 'AA', lvl: 0}) SET s.dist = 0, s.act = true;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  OPTIONAL MATCH (a:S WHERE a.act)-[r:E]->(b:S)
  WITH b, min(a.dist + r.d) AS nd
  WHERE b IS NOT NULL AND (b.dist IS NULL OR nd < b.dist)
  SET b.dist = nd, b.nxt = true
  WITH count(*) AS n
  MATCH (x:S WHERE x.act OR x.nxt) SET x.act = coalesce(x.nxt, false), x.nxt = false
  WITH n, count(*) AS _
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
RETURN count(*);

MATCH (z:P {label: 'ZZ'})
OPTIONAL MATCH (z2:S {label: 'ZZ', lvl: 0})
OPTIONAL MATCH (t:S WHERE t.lvl = t.top AND t.dist IS NOT NULL)
WITH z.dist AS part1, z2.dist AS p2, min(t.dist) AS deep
RETURN part1, CASE WHEN p2 IS NOT NULL AND (deep IS NULL OR deep >= p2) THEN p2 END AS part2;
