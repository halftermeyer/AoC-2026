// Advent of Code 2026 - Day 12: Unfathomable Workshop (graph variant)
// https://adventofcode.com/2026/day/12
// $data = puzzle input. Statements end with ';' at end of line.
// Example: rooms T, t, 9, 2 (part 1 = 19472200 after eight expansions; 40 with none: levels = 1).
// @params {levels: 9}
// @example-params {levels: 9}
// The recurrence of day12.cypher on a graph. Each room type is a (:Room {i, name, m}) node, m its 4 x 4 matrix of
// door-to-door distances at the current level (L, U, R, D; -1 when walls cut them: a list property cannot hold null). Its mundane layout is a maze
// of (:Cell) nodes joined by [:ADJ], with :Gate on the four door cells. Its template is a grid of (:Door) nodes, four
// per sub-room: [:THROUGH {w}] joins two doors of one sub-room (w = that room's previous-level distance) and [:CROSS]
// joins facing doors of neighbouring sub-rooms (one step); THROUGH only exists where the two doors connect. The middle border doors are the template's :Port nodes.

CYPHER 25
LET blocks = [b IN split($data, 'Room "') WHERE trim(b) <> '']
LET ns = reduce(s = '', b IN blocks | s + split(b, '')[0])
UNWIND range(0, size(blocks) - 1) AS i
LET rows = [l IN split(blocks[i], '\n')[1..] WHERE trim(l) <> '' | trim(l)]
LET n = size(rows) / 2
CREATE (:Room {i: i, name: split(blocks[i], '')[0], n: n,
  tpl: reduce(z = [], l IN rows[0..n] | z + [ch IN split(l, '') | size(split(ns, ch)[0])]),
  mun: reduce(z = '', l IN rows[n..] | z + l)});

CYPHER 25
CREATE INDEX room_i IF NOT EXISTS FOR (r:Room) ON (r.i);

CYPHER 25
CREATE INDEX cell_id IF NOT EXISTS FOR (c:Cell) ON (c.id);

CYPHER 25
CREATE INDEX door_id IF NOT EXISTS FOR (d:Door) ON (d.id);

// the mazes: open cells only; id = room * 1000 + cell
CYPHER 25
MATCH (r:Room)
LET g = split(r.mun, '')
UNWIND [j IN range(0, size(g) - 1) WHERE g[j] = '.'] AS j
CREATE (:Cell {id: r.i * 1000 + j, room: r.i, j: j});

CYPHER 25
// two MATCH clauses: in one, Relate (1.5.0, 1.6.0) loses x when there are fewer :Room than :Cell nodes (FEEDBACK 5.7)
MATCH (x:Cell)
MATCH (r:Room {i: x.room})
UNWIND [CASE WHEN x.j % r.n < r.n - 1 THEN x.id + 1 END, x.id + r.n] AS y
MATCH (b:Cell {id: y}) WHERE b.room = x.room
CREATE (x)-[:ADJ]->(b);

CYPHER 25
MATCH (r:Room)
LET c = r.n / 2
UNWIND range(0, 3) AS s
MATCH (x:Cell {id: r.i * 1000 + [c * r.n, c, c * r.n + r.n - 1, (r.n - 1) * r.n + c][s]})
SET x:Gate, x.side = s;

// level 0: the shortest walk between two gates of a maze
CYPHER 25
MATCH (r:Room)
CALL (r) {
  UNWIND range(0, 15) AS k
  OPTIONAL MATCH p = ANY SHORTEST (a:Gate {room: r.i, side: k / 4})-[:ADJ]-{1,400}(b:Gate {room: r.i, side: k % 4})
  WITH k, CASE WHEN k / 4 = k % 4 THEN 0 ELSE coalesce(length(p), -1) END AS d ORDER BY k
  RETURN collect(d) AS m
}
SET r.m = m;

// the templates: door id = room * 10000 + cell * 4 + side
CYPHER 25
MATCH (r:Room)
UNWIND range(0, size(r.tpl) - 1) AS j
UNWIND range(0, 3) AS s
CREATE (:Door {id: r.i * 10000 + j * 4 + s, t: r.i, j: j, side: s, room: r.tpl[j]});

CYPHER 25
MATCH (x:Door) WHERE x.side IN [2, 3]
MATCH (r:Room {i: x.t})
WITH x, r WHERE x.side = 2 AND x.j % r.n < r.n - 1 OR x.side = 3 AND x.j / r.n < r.n - 1
MATCH (y:Door {id: x.id + CASE x.side WHEN 2 THEN 4 ELSE 4 * r.n END - 2})
CREATE (x)-[:CROSS {w: 1}]->(y);

CYPHER 25
MATCH (r:Room)
LET c = r.n / 2
UNWIND range(0, 3) AS s
MATCH (x:Door {id: r.i * 10000 + [c * r.n, c, c * r.n + r.n - 1, (r.n - 1) * r.n + c][s] * 4 + s})
SET x:Port;

// part 1: one level per round. The THROUGH relationships are rebuilt from the sub-rooms' distances of the previous
// level, only between doors that connect (a predicate on w inside ANY SHORTEST would be simpler, but Relate 1.5.0
// enumerates walks then: FEEDBACK 3.15, fixed in 1.6.0), then each pair of ports is joined by ANY SHORTEST, and the route's weight is the sum of
// its w. Counting hops instead of weights is safe here: the rooms reachable from a port form a tree, so a
// route between two ports goes through the same sub-rooms whatever it costs, and inside one sub-room the direct
// THROUGH (one hop) is never longer than a detour through its third door (its distances are shortest paths).
CYPHER 25
UNWIND range(1, $levels) AS lv
CALL (lv) {
  OPTIONAL MATCH ()-[t:THROUGH]->()
  DELETE t
  WITH count(*) AS one
  MATCH (x:Door)
  MATCH (g:Room {i: x.room})
  UNWIND range(x.side + 1, 3) AS s
  WITH x, s, g.m[x.side * 4 + s] AS w WHERE w >= 0
  MATCH (y:Door {id: x.id - x.side + s})
  CREATE (x)-[:THROUGH {w: w}]->(y)
  WITH count(*) AS two
  MATCH (r:Room)
  CALL (r) {
    UNWIND range(0, 15) AS k
    OPTIONAL MATCH p = ANY SHORTEST
      (a:Port {t: r.i, side: k / 4})-[:THROUGH|CROSS]-{1,500}(b:Port {t: r.i, side: k % 4})
    WITH k, CASE WHEN k / 4 = k % 4 THEN 0 WHEN p IS NULL THEN -1
      ELSE reduce(s = 0, e IN relationships(p) | s + e.w) END AS d ORDER BY k
    RETURN collect(d) AS next
  }
  SET r.m = next
} IN TRANSACTIONS OF 1 ROW;

CYPHER 25
MATCH (r:Room {name: 'T'})
RETURN r.m[2] AS part1;
