// Advent of Code 2026 - Day 10: Icy Expanse (graph variant with clause annotations)
// https://adventofcode.com/2026/day/10
// $data = puzzle input. Statements end with ';' at end of line.
// Example: three regions (28, 36, 48: part 1 = 48384; 21, 16, 34: part 2 = 11424).
// @preview cypher-annotations
// @relate 1.5.0
// Relate 1.6.0 hides the cypher-annotations preview, so this variant runs on 1.5.0 only (the app offers to switch).
// The same program as day10.graph.cypher, with the cypher-annotations preview: `@name(params)` directly before a
// clause. Relate parses and discards them (they change nothing), so here they label what each step is and what
// stops a loop, where a comment would otherwise sit. One parameter may be positional; two or more must be named.

// part 1: every free cell is a node, linked to its free neighbours. Each pocket of a region is a tree with one robot
// and one shelter, so the robot's route is the tree's only path between them, and every other cell hangs off that
// path in dead ends. Peel the dead ends: a plain path cell with one neighbour left is a leaf; switch all leaves
// off (label :Off, part 2 still needs the whole maze), which makes new ones, until none is left. What survives is
// exactly the routes, and a route of k cells costs k - 1 moves: per region, moves = cells left - robots. (A
// pattern search would also work, but routes can be longer than the 500-hop cap; peeling takes as many rounds as the
// longest dead end.)
CYPHER 25
@phase('cells') LET regions = [r IN split($data, '\n\n') WHERE trim(r) <> '']
UNWIND range(0, size(regions) - 1) AS k
LET g = split(trim(regions[k]), '')
LET w = size(split(trim(regions[k]), '\n')[0]) + 1
UNWIND range(0, size(g) - 1) AS i
WITH k, g, w, i WHERE g[i] IN ['.', '@', 'S']
CREATE (:Cell {id: k * 100000 + i, region: k, i: i, kind: g[i], w: w,
  deg: size([j IN [i - 1, i + 1, i - w, i + w] WHERE g[j] IN ['.', '@', 'S']])});

CYPHER 25
@phase('cell index') CREATE INDEX cell_id IF NOT EXISTS FOR (c:Cell) ON (c.id);

// links to the right and below (ids of two regions are 100000 apart, so i + 1 never crosses into the next one)
CYPHER 25
@phase('links') MATCH (a:Cell)
UNWIND [a.id + 1, a.id + a.w] AS j
MATCH (b:Cell {id: j})
CREATE (a)-[:NEXT]->(b);

CYPHER 25
@phase('first leaves') MATCH (c:Cell {kind: '.'}) WHERE c.deg <= 1
SET c:Leaf;

// one layer of leaves per round; the neighbour of a peeled leaf loses a link and may become a leaf itself (robots
// and shelters never do). The loop stops (1 / 0, rolled back) once no leaf is left.
CYPHER 25
UNWIND range(1, 1_000_000) AS round
@loop(name: 'peel', until: 'no leaf left') CALL (round) {
  WITH CASE WHEN COUNT { (:Leaf) } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (c:Leaf)-[:NEXT]-(n) WHERE NOT n:Off
  WITH n, collect(c) AS gone
  SET n.deg = n.deg - size(gone)
  WITH n, gone, CASE WHEN n.deg <= 1 AND n.kind = '.' THEN [n] ELSE [] END AS leaf
  @step('new leaves') FOREACH (x IN leaf | SET x:Leaf)
  WITH gone
  UNWIND gone AS c
  SET c:Off
  REMOVE c:Leaf
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
@answer(part: 1) MATCH (c:Cell) WHERE NOT c:Off
WITH c.region AS region, count(c) - count(CASE WHEN c.kind = '@' THEN 1 END) AS moves
RETURN reduce(p = 1, m IN collect(moves) | p * m) AS part1;

// part 2: A* over joint positions, each one a (:State) node. A state holds the robots' cells (as ranks 0..m-1 of the
// region's free cells), g = instructions so far and h = the largest distance from a robot to its shelter (it never
// overestimates, and one instruction changes it by at most 1). Each round expands every open state with the least
// f = g + h; the first goal (h = 0) taken that way is optimal. Regions are searched one after the other. Moves are
// table lookups: the (:Region) node keeps, for every cell rank and direction, the rank of the cell a robot ends on
// (itself when a wall is in the way), and every cell's h.
// The open list is a property, open = f (-1 once closed), with an index, not a label: removing a label (or deleting
// a node) inside the loop makes every later round slower (FEEDBACK 3.14), and a finished region's states stay too.

// distance to the shelter: breadth-first rings from the shelters along the links
CYPHER 25
@phase('distance rings') MATCH (c:Cell {kind: 'S'})
SET c.h = 0, c:Ring;

CYPHER 25
UNWIND range(1, 1_000_000) AS round
@loop(name: 'rings', until: 'every cell has its distance') CALL (round) {
  WITH CASE WHEN COUNT { (:Ring) } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (c:Ring)
  REMOVE c:Ring
  WITH collect(c) AS ring
  UNWIND ring AS c
  MATCH (c)-[:NEXT]-(n) WHERE n.h IS NULL
  SET n.h = round, n:Ring
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
@phase('cell ranks') MATCH (c:Cell)
WITH c.region AS k, c ORDER BY c.i
WITH k, collect(c) AS cells
UNWIND range(0, size(cells) - 1) AS rank
WITH cells[rank] AS c, rank
SET c.rank = rank;

CYPHER 25
@phase('move tables') MATCH (c:Cell)
WITH c, [d IN [1, -1, c.w, -c.w] |
  coalesce(head([(c)-[:NEXT]-(x) WHERE x.i = c.i + d | x.rank]), c.rank)] AS to
WITH c.region AS k, c, to ORDER BY c.rank
WITH k, collect(to) AS tos, collect(c.h) AS hs,
  [r IN collect(CASE WHEN c.kind = '@' THEN c.rank END) WHERE r IS NOT NULL] AS robots
CREATE (:Region {k: k, to: coll.flatten(tos), h: hs, f: coll.max([r IN robots | hs[r]])})
@step('start state') CREATE (:State {
  key: toString(k) + ':' + reduce(t = '', r IN robots | t + toString(r) + ','), region: k,
  pos: robots, g: 0, h: coll.max([r IN robots | hs[r]]), f: coll.max([r IN robots | hs[r]]),
  open: coll.max([r IN robots | hs[r]])});

CYPHER 25
@phase('state index') CREATE INDEX state_key IF NOT EXISTS FOR (s:State) ON (s.key);

CYPHER 25
@phase('open-list index') CREATE INDEX state_open IF NOT EXISTS FOR (s:State) ON (s.open);

// one round: the open states of the first unfinished region with the least f (kept on the region: with this h, f
// never decreases along the search, so it only has to step up when its bucket is empty). A goal among them gives the
// region's answer; otherwise they are closed and their four successors merged in, a state already known only being
// updated when reached with fewer instructions.
CYPHER 25
UNWIND range(1, 1_000_000) AS round
@loop(name: 'A*', until: 'every region has its answer') CALL (round) {
  WITH COLLECT { MATCH (r:Region) WHERE r.answer IS NULL RETURN r ORDER BY r.k LIMIT 1 } AS rs
  WITH rs, CASE WHEN size(rs) = 0 THEN 1 / 0 ELSE 0 END AS go
  WITH rs[0] AS r
  WITH r, r.f AS f, COLLECT { MATCH (s:State {open: r.f}) WHERE s.region = r.k RETURN s } AS batch
  // no open state left at this f: the next round looks one higher
  SET r.f = CASE WHEN size(batch) = 0 THEN f + 1 ELSE f END
  WITH r, f, batch, any(s IN batch WHERE s.h = 0) AS done
  @branch('goal reached') CALL (r, f, done) {
    WITH r, f WHERE done
    SET r.answer = f
  }
  @branch('expand') CALL (r, batch, done) {
    WITH r, batch WHERE NOT done
    UNWIND batch AS s
    SET s.open = -1
    WITH r, s
    UNWIND range(0, 3) AS d
    WITH r, s, [p IN s.pos | r.to[p * 4 + d]] AS pos
    WITH r, pos, min(s.g) + 1 AS g
    WITH r, pos, g, coll.max([p IN pos | r.h[p]]) AS h
    @step('new or shorter')
    MERGE (c:State {key: toString(r.k) + ':' + reduce(t = '', p IN pos | t + toString(p) + ',')})
      ON CREATE SET c.region = r.k, c.pos = pos, c.h = h, c.g = g, c.f = g + h, c.open = g + h
    WITH c, g WHERE g < c.g
    SET c.g = g, c.f = g + c.h, c.open = g + c.h
  }
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
@answer(part: 2) MATCH (r:Region)
RETURN reduce(p = 1, m IN collect(r.answer) | p * m) AS part2;
