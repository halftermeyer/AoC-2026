// Advent of Code 2022 - Day 17: Pyroclastic Flow  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/17
// Port: LOAD CSV -> split($data, ''); the rock shapes file (shapes.txt, from the puzzle text) is inlined as a
// string literal; apoc.coll.split(lines, null) -> reduce; apoc.nodes.link -> UNWIND range + CREATE;
// apoc.periodic.iterate(DETACH DELETE) -> CALL IN TRANSACTIONS; apoc.convert.toJson(sprite) + apoc.cypher.run
// (JSON round trip of the sprite) -> two integer list properties sprite_dx / sprite_dy;
// apoc.periodic.commit(apoc.cypher.runMany(6 statements)) -> fixed-point loop whose body runs the six
// statements as sequential CALL {} blocks. The original has no part 2.
// Part 2 (new): the 9x(3*rocks) :Pix grid cannot reach 10^12 rocks, so part 2 drops 5,000 rocks in one reduce
// (a row = integer of 7 bits, tested with / and %: no bitwise operators), records the height after each rock,
// then looks for the smallest period p whose last 1,000 height deltas repeat p rocks earlier and extrapolates.
// @params {shape_nb: 2022}
// @example-params {shape_nb: 2022}

CREATE CONSTRAINT pix_x_y
IF NOT EXISTS
FOR (p:Pix) REQUIRE (p.x, p.y) IS NODE KEY;

MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 100 ROWS;

// parse
UNWIND split($data, '') AS dir
CREATE (jet:Jet {direction: dir})
WITH collect (jet) AS jet_pattern
UNWIND range(0, size(jet_pattern)-2) AS i
WITH jet_pattern[i] AS a, jet_pattern[i+1] AS b
CREATE (a)-[:NEXT]->(b);

MATCH (first:Jet WHERE NOT EXISTS {()-[:NEXT]->(first)}),
(last:Jet WHERE NOT EXISTS {(last)-[:NEXT]->()})
SET first:Current:First
CREATE (last)-[:NEXT]->(first);

// parse rocks
CYPHER 25
WITH split('####\n\n.#.\n###\n.#.\n\n..#\n..#\n###\n\n#\n#\n#\n#\n\n##\n##', '\n') AS lines
UNWIND reduce(acc = [[]], l IN lines | CASE l WHEN '' THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + l] END) AS value
WITH reverse(value) AS shape
UNWIND range (0, size(shape)-1) AS delta_y
WITH *, split(shape[delta_y], '') AS row
UNWIND range(0, size(row)-1) AS delta_x
WITH *, delta_x, row[delta_x] AS sym
WHERE sym = "#"
WITH shape, delta_x, delta_y
WITH shape, collect(delta_x) AS dxs, collect(delta_y) AS dys
CREATE (r:RockType {sprite_dx: dxs, sprite_dy: dys})
WITH collect(r) AS rocks
UNWIND range(0, size(rocks)-2) AS i
WITH rocks[i] AS a, rocks[i+1] AS b
CREATE (a)-[:NEXT]->(b);

MATCH (first:RockType WHERE NOT EXISTS {()-[:NEXT]->(first)}),
(last:RockType WHERE NOT EXISTS {(last)-[:NEXT]->()})
SET first:Current:First
CREATE (last)-[:NEXT]->(first);

// CREATE GRID
UNWIND range(0,8) AS x
UNWIND range(0, 3 * $shape_nb) AS y
CREATE (p:Pix {x:x, y: y});

MATCH (p:Pix)
WITH DISTINCT p.x AS x
MATCH (p:Pix WHERE p.x = x)
WITH x, p, p.y AS y
ORDER BY y DESC
WITH x, collect(p) AS col
UNWIND range(0, size(col)-2) AS i
WITH col[i] AS a, col[i+1] AS b
CREATE (a)-[:DOWN]->(b);

MATCH (p:Pix)
WITH DISTINCT p.y AS y
MATCH (p:Pix WHERE p.y = y)
WITH y, p, p.x AS x
ORDER BY x
WITH y, collect(p) AS row
UNWIND range(0, size(row)-2) AS i
WITH row[i] AS a, row[i+1] AS b
CREATE (a)-[:RIGHT]->(b);

MATCH (a)-[:RIGHT]->(b)
CREATE (a)-[:ASIDE {direction: ">"}]->(b)
CREATE (b)-[:ASIDE {direction: "<"}]->(a);

MATCH (p:Pix WHERE p.y = 0)
SET p:Rest:Bottom;
MATCH (p:Pix WHERE p.x IN [0,8])
SET p:Rest:Wall;

CREATE (:Counter {val: $shape_nb + 1, new_sprite: true});

///////// END OF SETUP ///////

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // GET HEIGTH
  CALL {
    MATCH (c:Counter WHERE c.new_sprite)
    SET c.val = c.val -1, c. new_sprite = false
    WITH c
    MATCH (p:Pix&Rest&!Wall)
    WITH p.y AS y ORDER BY y DESC
    LIMIT 1
    WITH y AS height
    // GET CURRENT SHAPE
    MATCH (rock:RockType&Current)-[:NEXT]->(next_rock)
    WITH *
    REMOVE rock:Current
    SET next_rock:Current
    WITH height, rock
    // PLACE SPRITE
    WITH *, 3 AS x_ref, height + 4 AS y_ref
    UNWIND range(0, size(rock.sprite_dx)-1) AS i
    WITH rock, {x: x_ref + rock.sprite_dx[i], y: y_ref + rock.sprite_dy[i]} AS pix
    MATCH (p:Pix {x: pix.x, y: pix.y})
    SET p:Falling
  }
  // LET IT MOVE
  CALL {
    MATCH (p:Pix&Falling)
    WITH collect(p) AS ps
    MATCH (jet:Jet&Current)-[:NEXT]->(next_jet:Jet)
    REMOVE jet:Current
    SET next_jet:Current
    WITH ps, jet.direction AS dir
    WHERE none(p IN ps WHERE EXISTS {(p)-[:ASIDE {direction: dir}]->(:Wall|Rest)})
    UNWIND ps AS p
    MATCH (p)-[:ASIDE {direction: dir}]->(new_p:Pix)
    REMOVE p:Falling
    SET new_p:FallingSoon
  }
  CALL {
    MATCH (p:FallingSoon)
    REMOVE p:FallingSoon
    SET p:Falling
  }
  CALL {
    MATCH (p:Pix&Falling), (c:Counter)
    WITH c, collect(p) AS ps
    WHERE any(p IN ps WHERE EXISTS {(p)-[:DOWN]->(:Bottom|Rest)})
    SET c.new_sprite = true
    WITH ps
    UNWIND ps AS p
    REMOVE p:Falling
    SET p:Rest
  }
  CALL {
    MATCH (p:Pix&Falling)
    MATCH (p)-[:DOWN]->(new_p:Pix)
    REMOVE p:Falling
    SET new_p:FallingSoon
  }
  CALL {
    MATCH (p:FallingSoon)
    REMOVE p:FallingSoon
    SET p:Falling
  }
  MATCH (c:Counter)
  WITH c.val AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

MATCH (p:Pix&Rest&!Wall)
WITH p.y AS y ORDER BY y DESC
LIMIT 1
RETURN y AS part1;

// Part 2
CYPHER 25
LET jets = [c IN split(trim($data), '') | CASE c WHEN '<' THEN -1 ELSE 1 END]
LET nj = size(jets)
LET shapes = [[[0, 0], [1, 0], [2, 0], [3, 0]], [[1, 0], [0, 1], [1, 1], [2, 1], [1, 2]],
              [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]], [[0, 0], [0, 1], [0, 2], [0, 3]], [[0, 0], [1, 0], [0, 1], [1, 1]]]
LET p2 = [1, 2, 4, 8, 16, 32, 64]
LET N = 5000
LET sim = reduce(st = {grid: [], j: 0, hs: [0]}, k IN range(0, N - 1) |
  reduce(z = null, cells IN [shapes[k % 5]] |
    reduce(z2 = null, fin IN [reduce(f = {x: 2, y: size(st.grid) + 3, j: st.j, done: false}, blk IN range(1, 30) |
        CASE WHEN f.done THEN f ELSE
        reduce(f2 = f, _ IN range(1, 30) |
          CASE WHEN f2.done THEN f2 ELSE
          reduce(z3 = null, nx IN [f2.x + jets[f2.j]] |
            reduce(z4 = null, x IN [CASE WHEN all(c IN cells WHERE 0 <= nx + c[0] <= 6 AND
                  (f2.y + c[1] >= size(st.grid) OR (st.grid[f2.y + c[1]] / p2[nx + c[0]]) % 2 = 0)) THEN nx ELSE f2.x END] |
              CASE WHEN all(c IN cells WHERE f2.y - 1 + c[1] >= 0 AND
                  (f2.y - 1 + c[1] >= size(st.grid) OR (st.grid[f2.y - 1 + c[1]] / p2[x + c[0]]) % 2 = 0))
                THEN {x: x, y: f2.y - 1, j: (f2.j + 1) % nj, done: false}
                ELSE {x: x, y: f2.y, j: (f2.j + 1) % nj, done: true} END))
          END)
        END)] |
      reduce(z5 = null, top IN [fin.y + reduce(m = 0, c IN cells | CASE WHEN c[1] > m THEN c[1] ELSE m END)] |
        reduce(z6 = null, g IN [st.grid[0..fin.y] +
              [i IN range(fin.y, top) | coalesce(st.grid[i], 0) + reduce(a = 0, c IN [c IN cells WHERE fin.y + c[1] = i] | a + p2[fin.x + c[0]])] +
              st.grid[top + 1..]] |
          {grid: g, j: fin.j, hs: st.hs + [size(g)]})))))
LET hs = sim.hs
LET d = [i IN range(1, N) | hs[i] - hs[i - 1]]
LET L = 1000
LET p = reduce(p = null, q IN range(1, N - L) |
  CASE WHEN p IS NOT NULL THEN p WHEN d[N - L - q..N - q] = d[N - L..N] THEN q END)
LET target = 1000000000000
LET m = target - (N - p)
RETURN hs[2022] AS check_part1, p AS period, hs[N - p + m % p] + (m / p) * (hs[N] - hs[N - p]) AS part2;
