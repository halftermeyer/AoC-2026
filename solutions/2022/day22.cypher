// Advent of Code 2022 - Day 22: Monkey Map  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/22
// Port: LOAD CSV -> split($data, '\n') (blank line skipped by split(line, '') = []); apoc.nodes.link -> UNWIND
// range + CREATE; apoc.text.regexGroups('(\d+)(\w{0,1})') + apoc.coll.flatten -> replace R/L by ',R,'/',L,'
// and split; apoc.periodic.iterate -> CALL IN TRANSACTIONS; apoc.periodic.commit(apoc.cypher.runMany(3
// statements)) -> fixed-point loop with sequential CALL {} blocks. apoc.path.expandConfig(pos,
// {relationshipFilter: dir.type, minLevel: 0, maxLevel: step.val, uniqueness: "NONE"}) (dynamic relationship
// type and direction) -> a conditional CALL with one QPP walk per direction,
// MATCH REPEATABLE ELEMENTS (pos)(()-[r:RIGHT]->()){0,50}(target) WHERE size(r) <= step.val (walks are at most
// 50 here). The loop tests "no Current step left" first and the last step drops :Current (the original's last
// round returns 0 and is committed by periodic.commit; the 1/0 loop would roll it back).
// Part 2 hard-codes the real input's cube net (faces of 50): it does not apply to the example.

// ===================== PART 1 =====================
MATCH (n) DETACH DELETE n;

// PARSE MAP

CREATE CONSTRAINT tile_x_y
IF NOT EXISTS
FOR (t:Tile) REQUIRE (t.x, t.y) IS NODE KEY;

UNWIND split($data, '\n') AS line
WITH collect(line) AS lines
WITH lines[..-1] AS lines
WITH [ix IN range (0, size(lines)-1)| {y:ix+1, row:lines[ix]}] AS lines
UNWIND lines AS line
WITH split(line.row, '') AS row, line.y AS y
WITH [ix IN range (0, size(row)-1)| {x:ix+1, y:y, tile:row[ix]}] AS row
UNWIND row AS tile
WITH tile WHERE tile.tile <> " "
CREATE (t:Tile)
    SET t = tile;

MATCH (t:Tile)
WITH DISTINCT t.x AS x
MATCH (t:Tile WHERE t.x = x)
WITH x, t, t.y AS y
ORDER BY y
WITH x, collect(t) AS col
CALL (col) {
UNWIND range(0, size(col)-2) AS i
WITH col[i] AS a, col[i+1] AS b
CREATE (a)-[:DOWN]->(b)
}
WITH col[0] AS first, col[-1] AS last
CREATE (last)-[:DOWN]->(first);

MATCH (t:Tile)
WITH DISTINCT t.y AS y
MATCH (t:Tile WHERE t.y = y)
WITH y, t, t.x AS x
ORDER BY x
WITH y, collect(t) AS row
CALL (row) {
UNWIND range(0, size(row)-2) AS i
WITH row[i] AS a, row[i+1] AS b
CREATE (a)-[:RIGHT]->(b)
}
WITH row[0] AS first, row[-1] AS last
CREATE (last)-[:RIGHT]->(first);

MATCH (t:Tile {y:1})
WITH t.x AS x, t
ORDER BY x LIMIT 1
SET t:Init:Current;

// PARSE PATH

UNWIND split($data, '\n') AS line
WITH collect(line)[-1] AS line
WITH line
WITH split(replace(replace(line, 'R', ',R,'), 'L', ',L,'), ',') AS parsedLine
WITH [x IN parsedLine WHERE x <> ""] AS parsedLine
WITH [ix IN range(0, size(parsedLine)-1)|
    {
        ix: ix,
        val: CASE
                WHEN parsedLine[ix] IN ['R','L']
                THEN parsedLine[ix]
                ELSE toInteger(parsedLine[ix])
            END,
        type:CASE
                WHEN parsedLine[ix] IN ['R','L']
                THEN "rotate"
                ELSE "walk"
            END
    }] AS parsedLine
UNWIND parsedLine AS step
CREATE (s:Step)
    SET s = step;

MATCH (s:Step)
WITH s.ix AS ix, s
ORDER BY ix
WITH collect(s) AS steps
UNWIND range(0, size(steps)-2) AS i
WITH steps[i] AS a, steps[i+1] AS b
CREATE (a)-[:NEXT]->(b);

MATCH (s:Step {ix:0})
SET s:Init:Current;

CREATE
  (r:Direction:init:Current {sym:">", type:"RIGHT>", val:0}),
  (d:Direction {sym:"v", type:"DOWN>", val:1}),
  (l:Direction {sym:"<", type:"<RIGHT", val:2}),
  (u:Direction {sym:"^", type:"<DOWN", val:3})
CREATE (r)-[:ROTATE {val:'R'}]->(d)-[:ROTATE {val:'R'}]->
  (l)-[:ROTATE {val:'R'}]->(u)-[:ROTATE {val:'R'}]->(r)
CREATE (r)-[:ROTATE {val:'L'}]->(u)-[:ROTATE {val:'L'}]->
  (l)-[:ROTATE {val:'L'}]->(d)-[:ROTATE {val:'L'}]->(r);

MATCH (t:Tile WHERE t.tile = "#")
DETACH DELETE t;

/// RUN
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  WITH COUNT {(:Step&Current)} AS limit
  WITH CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
  CALL {
    MATCH (pos:Tile&Current), (step:Step&Current), (dir:Direction&Current)
    WHERE step.type = "rotate"
    MATCH (dir)-[:ROTATE {val:step.val}]->(new_dir:Direction)
    REMOVE dir:Current
    SET new_dir:Current
  }
  CALL {
    MATCH (pos:Tile&Current), (step:Step&Current), (dir:Direction&Current)
    WHERE step.type = "walk"
    // apoc.path.expandConfig(pos, {relationshipFilter: <dir>, minLevel: 0, maxLevel: step.val, uniqueness: "NONE"})
    CALL (pos, dir, step) {
    WHEN dir.type = "RIGHT>" THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()-[r:RIGHT]->()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "<RIGHT" THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()<-[r:RIGHT]-()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "DOWN>" THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()-[r:DOWN]->()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "<DOWN" THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()<-[r:DOWN]-()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    }
    WITH *, target, len
    ORDER BY len DESC limit 1
    REMOVE pos:Current
    SET target:Current
  }
  CALL {
    MATCH (step:Step&Current)
    REMOVE step:Current
    WITH step
    MATCH (step)-[:NEXT]->(next_step:Step)
    SET next_step:Current
  }
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

MATCH (pos:Tile&Current),(dir:Direction&Current)
RETURN 1000 * pos.y + 4 * pos.x + dir.val AS part1;

// ===================== PART 2 =====================
MATCH (n) DETACH DELETE n;

// PARSE MAP

CREATE CONSTRAINT tile_x_y
IF NOT EXISTS
FOR (t:Tile) REQUIRE (t.x, t.y) IS NODE KEY;

UNWIND split($data, '\n') AS line
WITH collect(line) AS lines
WITH lines[..-1] AS lines
WITH [ix IN range (0, size(lines)-1)| {y:ix+1, row:lines[ix]}] AS lines
UNWIND lines AS line
WITH split(line.row, '') AS row, line.y AS y
WITH [ix IN range (0, size(row)-1)| {x:ix+1, y:y, tile:row[ix]}] AS row
UNWIND row AS tile
WITH tile WHERE tile.tile <> " "
CREATE (t:Tile)
    SET t = tile;

MATCH (t:Tile)
WITH t, (t.x-1)/50 + 1 AS X
SET t.X = X;
MATCH (t:Tile)
WITH t, (t.y-1)/50 + 1 AS Y
SET t.Y = Y;

MATCH (t:Tile)
WITH DISTINCT t.x AS x, t.Y AS Y
MATCH (t:Tile WHERE t.x = x AND t.Y = Y)
WITH x, t, t.y AS y, Y
ORDER BY y
WITH x, Y, collect(t) AS col
UNWIND range(0, size(col)-2) AS i
WITH col[i] AS a, col[i+1] AS b
CREATE (a)-[:DOWN]->(b);

MATCH (t:Tile)
WITH DISTINCT t.y AS y, t.X AS X
MATCH (t:Tile WHERE t.y = y AND t.X = X)
WITH y, t, t.x AS x, X
ORDER BY x
WITH y, X, collect(t) AS col
UNWIND range(0, size(col)-2) AS i
WITH col[i] AS a, col[i+1] AS b
CREATE (a)-[:RIGHT]->(b);

MATCH (t:Tile {y:1})
WITH t.x AS x, t
ORDER BY x LIMIT 1
SET t:Init:Current;

// Build the Cube
// green rels
UNWIND [{X:2,Y:1}, {X:2,Y:2}, {X:2,Y:3}] AS box
MATCH (a:Tile)<-[:DOWN]-(b:Tile)
WHERE all(x IN [a, b] WHERE x.X = box.X
AND x.Y = box.Y)
CREATE (a)-[:GREEN]->(b);

UNWIND [{X:1,Y:4}] AS box
MATCH (a:Tile)-[:RIGHT]->(b:Tile)
WHERE all(x IN [a, b] WHERE x.X = box.X
AND x.Y = box.Y)
CREATE (a)-[:GREEN]->(b);

// blue rels
UNWIND [{X:1,Y:3}, {X:1,Y:4}, {X:3,Y:1}] AS box
MATCH (a:Tile)<-[:DOWN]-(b:Tile)
WHERE all(x IN [a, b] WHERE x.X = box.X
AND x.Y = box.Y)
CREATE (a)-[:BLUE]->(b);

UNWIND [{X:2,Y:2}] AS box
MATCH (a:Tile)-[:RIGHT]->(b:Tile)
WHERE all(x IN [a, b] WHERE x.X = box.X
AND x.Y = box.Y)
CREATE (a)-[:BLUE]->(b);

// black rels

UNWIND [{X:2,Y:1}, {X:3,Y:1}] AS box
MATCH (a:Tile)-[:RIGHT]->(b:Tile)
WHERE all(x IN [a, b] WHERE x.X = box.X
AND x.Y = box.Y)
CREATE (a)-[:BLACK]->(b);

UNWIND [{X:1,Y:3}, {X:2,Y:3}] AS box
MATCH (a:Tile)<-[:RIGHT]-(b:Tile)
WHERE all(x IN [a, b] WHERE x.X = box.X
AND x.Y = box.Y)
CREATE (a)-[:BLACK]->(b);

//////CUBE EDGES

// GREEN EDGES
WITH {X:2, Y:2} AS src, {X:2, Y:1} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:GREEN]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY x ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:GREEN]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY x ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:GREEN]->(t);

WITH {X:2, Y:3} AS src, {X:2, Y:2} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:GREEN]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY x ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:GREEN]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY x ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:GREEN]->(t);

WITH {X:1, Y:4} AS src, {X:2, Y:3} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:GREEN]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY y ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:GREEN]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY x ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:GREEN]->(t);

WITH {X:2, Y:1} AS src, {X:1, Y:4} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:GREEN]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY x ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:GREEN]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY y ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:GREEN]->(t);

// BLUE EDGES

WITH {X:1, Y:4} AS src, {X:1, Y:3} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLUE]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY x ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLUE]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY x ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLUE]->(t);

WITH {X:1, Y:3} AS src, {X:2, Y:2} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLUE]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY x ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLUE]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY y ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLUE]->(t);

WITH {X:2, Y:2} AS src, {X:3, Y:1} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLUE]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY y ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLUE]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY x ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLUE]->(t);

WITH {X:3, Y:1} AS src, {X:1, Y:4} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLUE]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY x ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLUE]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY x ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLUE]->(t);

// BLACK EDGES

WITH {X:2, Y:1} AS src, {X:3, Y:1} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLACK]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY y ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLACK]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY y ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLACK]->(t);

WITH {X:2, Y:3} AS src, {X:1, Y:3} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLACK]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY y ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLACK]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY y ASC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLACK]->(t);

WITH {X:3, Y:1} AS src, {X:2, Y:3} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLACK]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY y ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLACK]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY y DESC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLACK]->(t);

WITH {X:1, Y:3} AS src, {X:2, Y:1} AS tgt
MATCH (t_src:Tile {X:src.X, Y:src.Y})
WHERE NOT EXISTS {(t_src)-[:BLACK]->()}
WITH tgt, t_src, t_src.x AS x, t_src.y AS y
ORDER BY y ASC
WITH tgt, collect(t_src) AS t_src_s
MATCH (t_tgt:Tile {X:tgt.X, Y:tgt.Y})
WHERE NOT EXISTS {()-[:BLACK]->(t_tgt)}
WITH t_src_s, t_tgt, t_tgt.x AS x, t_tgt.y AS y
ORDER BY y DESC
WITH t_src_s, collect(t_tgt) AS t_tgt_s
UNWIND range(0, size(t_src_s)-1) AS ix
WITH ix, t_src_s[ix] AS s, t_tgt_s[ix] AS t
CREATE (s)-[:BLACK]->(t);


//// END CUBE

// PARSE PATH

UNWIND split($data, '\n') AS line
WITH collect(line)[-1] AS line
WITH line
WITH split(replace(replace(line, 'R', ',R,'), 'L', ',L,'), ',') AS parsedLine
WITH [x IN parsedLine WHERE x <> ""] AS parsedLine
WITH [ix IN range(0, size(parsedLine)-1)|
    {
        ix: ix,
        val: CASE
                WHEN parsedLine[ix] IN ['R','L']
                THEN parsedLine[ix]
                ELSE toInteger(parsedLine[ix])
            END,
        type:CASE
                WHEN parsedLine[ix] IN ['R','L']
                THEN "rotate"
                ELSE "walk"
            END
    }] AS parsedLine
UNWIND parsedLine AS step
CREATE (s:Step)
    SET s = step;

MATCH (s:Step)
WITH s.ix AS ix, s
ORDER BY ix
WITH collect(s) AS steps
UNWIND range(0, size(steps)-2) AS i
WITH steps[i] AS a, steps[i+1] AS b
CREATE (a)-[:NEXT]->(b);

MATCH (s:Step {ix:0})
SET s:Init:Current;

CREATE
  (r:Direction {sym:">", type:"RIGHT", natural:true, val:0}),
  (d:Direction {sym:"v", type:"DOWN", natural:true, val:1}),
  (l:Direction {sym:"<", type:"RIGHT", natural:false, val:2}),
  (u:Direction {sym:"^", type:"DOWN", natural:false, val:3})
CREATE (r)-[:ROTATE {val:'R'}]->(d)-[:ROTATE {val:'R'}]->
  (l)-[:ROTATE {val:'R'}]->(u)-[:ROTATE {val:'R'}]->(r)
CREATE (r)-[:ROTATE {val:'L'}]->(u)-[:ROTATE {val:'L'}]->
  (l)-[:ROTATE {val:'L'}]->(d)-[:ROTATE {val:'L'}]->(r);

CREATE
  (gn:CubeDirection {type:"GREEN", natural:true}),
  (gr:CubeDirection {type:"GREEN", natural:false}),
  (un:CubeDirection {type:"BLUE", natural:true}),
  (ur:CubeDirection {type:"BLUE", natural:false}),
  (an:CubeDirection:init:Current {type:"BLACK", natural:true}),
  (ar:CubeDirection {type:"BLACK", natural:false});

MATCH (cd:CubeDirection)
UNWIND [{X:2,Y:1},{X:3,Y:1},{X:2,Y:2},{X:1,Y:3},{X:2,Y:3},{X:1,Y:4}] AS face
WITH {X:face.X, Y:face.Y, dir:cd.type, natural:cd.natural} AS box, cd, face
MATCH (a {X:box.X, Y:box.Y})-[dir WHERE type(dir)=box.dir]->(b {X:box.X, Y:box.Y})
OPTIONAL MATCH(a)-[r1 WHERE type(r1) <> type(dir)]->(b)
OPTIONAL MATCH (a)<-[r2 WHERE type(r2) <> type(dir)]-(b)
WITH [{dir:type(r1),ori:box.natural},{dir:type(r2),ori:NOT box.natural}] AS rl_dirs,
  box, cd, face
UNWIND rl_dirs AS rl_dir
WITH rl_dir, box, cd, face
WHERE rl_dir.dir IS NOT NULL
RETURN box, collect(rl_dir)[0] AS rl_dir, cd, face;

MATCH (cd:CubeDirection)
UNWIND [{X:2,Y:1},{X:3,Y:1},{X:2,Y:2},{X:1,Y:3},{X:2,Y:3},{X:1,Y:4}] AS face
WITH {X:face.X, Y:face.Y, dir:cd.type, natural:cd.natural} AS box, cd, face
MATCH (a {X:box.X, Y:box.Y})-[dir WHERE type(dir)=box.dir]->(b {X:box.X, Y:box.Y})
OPTIONAL MATCH(a)-[r1 WHERE type(r1) <> type(dir)]->(b)
OPTIONAL MATCH (a)<-[r2 WHERE type(r2) <> type(dir)]-(b)
WITH [{dir:type(r1),ori:box.natural},{dir:type(r2),ori:NOT box.natural}] AS rl_dirs,
  box, cd, face
UNWIND rl_dirs AS rl_dir
WITH rl_dir, box, cd, face
WHERE rl_dir.dir IS NOT NULL
WITH box, collect(rl_dir)[0] AS rl_dir, cd, face
MATCH (rl_dir_eq:Direction {type: rl_dir.dir, natural: rl_dir.ori})
CREATE (cd)-[:SAME_AS {X:face.X, Y: face.Y}]->(rl_dir_eq);


MATCH (t:Tile WHERE t.tile = "#")
CALL (t) { DETACH DELETE t } IN TRANSACTIONS OF 100 ROWS;


//// END OF SETUP

/// RUN
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  WITH COUNT {(:Step&Current)} AS limit
  WITH CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
  CALL {
    MATCH (pos:Tile&Current), (step:Step&Current), (dir:CubeDirection&Current)
    WHERE step.type = "rotate"
    MATCH (dir)-[:SAME_AS {X:pos.X, Y:pos.Y}]->(eqdir:Direction)
      -[:ROTATE {val:step.val}]->(new_eq_dir:Direction)
        <-[:SAME_AS {X:pos.X, Y:pos.Y}]-(new_dir:CubeDirection)
    REMOVE dir:Current
    SET new_dir:Current
  }
  CALL {
    MATCH (pos:Tile&Current), (step:Step&Current), (dir:CubeDirection&Current)
    WHERE step.type = "walk"
    // apoc.path.expandConfig(pos, {relationshipFilter: <dir>, minLevel: 0, maxLevel: step.val, uniqueness: "NONE"})
    CALL (pos, dir, step) {
    WHEN dir.type = "GREEN" AND dir.natural THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()-[r:GREEN]->()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "GREEN" AND NOT dir.natural THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()<-[r:GREEN]-()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "BLUE" AND dir.natural THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()-[r:BLUE]->()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "BLUE" AND NOT dir.natural THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()<-[r:BLUE]-()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "BLACK" AND dir.natural THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()-[r:BLACK]->()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    WHEN dir.type = "BLACK" AND NOT dir.natural THEN {
      MATCH REPEATABLE ELEMENTS (pos)(()<-[r:BLACK]-()){0,50}(target)
      WHERE size(r) <= step.val
      RETURN target, size(r) + 1 AS len
    }
    }
    WITH *, target, len
    ORDER BY len DESC limit 1
    REMOVE pos:Current
    SET target:Current
  }
  CALL {
    MATCH (step:Step&Current)
    REMOVE step:Current
    WITH step
    MATCH (step)-[:NEXT]->(next_step:Step)
    SET next_step:Current
  }
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

MATCH (pos:Tile&Current)
MATCH (dir:CubeDirection&Current)-[:SAME_AS {X:pos.X,Y:pos.Y}]->(eqdir:Direction)
RETURN 1000 * pos.y + 4 * pos.x + eqdir.val AS part2;
