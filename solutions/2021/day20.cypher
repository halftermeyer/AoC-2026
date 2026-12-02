// Advent of Code 2021 - Day 20: Trench Map  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/20
// The image is padded with 56 dark pixels on each side and wrapped as a torus (the original's model),
// so the infinite background flips consistently. The original runs the 50 steps (part 2) in one go:
// here 2 steps give part 1, then 48 more give part 2.

// The original's composite NODE KEY (n.x, n.y) makes every SET n.val ~3x slower here (155 s native, WASM over
// 300 s): replaced by a composite range index (MERGE still finds the pixels through it).
CREATE INDEX pix_coords IF NOT EXISTS FOR (n:Pixel) ON (n.x, n.y);

// (apoc.periodic.commit batched delete -> CALL IN TRANSACTIONS)
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

// (LOAD CSV + linenumber() -> split($data) + index)
CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS ix
WITH lines[ix] AS line, ix + 1 AS lno
WHERE lno = 1
CREATE (algo:Algorithm {code: split(line,'')});

// (lno > 1 -> lno > 2: the blank separator line is a row of its own in $data)
CYPHER 25
LET all_lines = split($data, '\n')
UNWIND range(0, size(all_lines) - 1) AS ix
WITH all_lines[ix] AS line, ix + 1 AS lno
WHERE lno > 2
WITH [i IN range(0,55)|"."]+split(line, '')+[i IN range(0, 55)|"."] AS line, lno ORDER BY lno
WITH collect(line) AS lines
WITH [l IN range(0,55) | [i IN range(0,size(lines[0])-1)|"."]]+lines+[l IN range(0,55) | [i IN range(0,size(lines[0])-1)|"."]] AS lines
WITH [i IN range(0, size(lines)-1) | {line: lines[i], lno: i}] AS lines
UNWIND lines AS line
WITH line.line AS line, line.lno AS y
FOREACH (x IN range(0, size(line)-1) | CREATE (p:Pixel {x:x, y:y, val: CASE line[x] WHEN "#" THEN 1 ELSE 0 END}));

// create rels
MATCH (n:Pixel)
WITH max (n.x) AS max_x, max (n.y) AS max_y, count(n) AS _
MATCH (p:Pixel)
FOREACH (y IN range(-1, 1) |
  FOREACH (x IN range(-1, 1) |
    MERGE (n:Pixel {x: (max_x + 1 +p.x + x) % (max_x + 1),
      y: (max_y + 1 + p.y + y) % (max_y + 1)})
    CREATE (p)-[:NEXT_TO {x: x, y: y, ordinal: x+1 + (y+1)*3,
      factor: 2^(8-(x+1 + (y+1)*3))}]->(n)
    )
  );

// convolution (apoc.periodic.iterate batchSize 1 -> CALL IN TRANSACTIONS OF 1 ROW)
UNWIND range(1,2) AS i
CALL (i) {
  MATCH (algo:Algorithm)
  MATCH (n:Pixel)-[r:NEXT_TO]->(m:Pixel)
  WITH algo, n, r, m
  WITH algo, n, count(r) AS convol_size, toInteger(sum(r.factor * m.val)) AS val
  WITH n, convol_size, val, CASE algo.code[val]
    WHEN '#' THEN 1 ELSE 0 END AS new_pix
  WHERE convol_size = 9
  SET n.val = new_pix
} IN TRANSACTIONS OF 1 ROW;

MATCH (n:Pixel)
RETURN sum (n.val) AS part1;

// The writes of a CALL IN TRANSACTIONS statement are only reclaimed when it ends (memory grows ~0.5 KB
// per SET): the 48 remaining steps run as 6 statements of 8.
UNWIND range(3,10) AS i
CALL (i) {
  MATCH (algo:Algorithm)
  MATCH (n:Pixel)-[r:NEXT_TO]->(m:Pixel)
  WITH algo, n, r, m
  WITH algo, n, count(r) AS convol_size, toInteger(sum(r.factor * m.val)) AS val
  WITH n, convol_size, val, CASE algo.code[val]
    WHEN '#' THEN 1 ELSE 0 END AS new_pix
  WHERE convol_size = 9
  SET n.val = new_pix
} IN TRANSACTIONS OF 1 ROW;

UNWIND range(11,18) AS i
CALL (i) {
  MATCH (algo:Algorithm)
  MATCH (n:Pixel)-[r:NEXT_TO]->(m:Pixel)
  WITH algo, n, r, m
  WITH algo, n, count(r) AS convol_size, toInteger(sum(r.factor * m.val)) AS val
  WITH n, convol_size, val, CASE algo.code[val]
    WHEN '#' THEN 1 ELSE 0 END AS new_pix
  WHERE convol_size = 9
  SET n.val = new_pix
} IN TRANSACTIONS OF 1 ROW;

UNWIND range(19,26) AS i
CALL (i) {
  MATCH (algo:Algorithm)
  MATCH (n:Pixel)-[r:NEXT_TO]->(m:Pixel)
  WITH algo, n, r, m
  WITH algo, n, count(r) AS convol_size, toInteger(sum(r.factor * m.val)) AS val
  WITH n, convol_size, val, CASE algo.code[val]
    WHEN '#' THEN 1 ELSE 0 END AS new_pix
  WHERE convol_size = 9
  SET n.val = new_pix
} IN TRANSACTIONS OF 1 ROW;

UNWIND range(27,34) AS i
CALL (i) {
  MATCH (algo:Algorithm)
  MATCH (n:Pixel)-[r:NEXT_TO]->(m:Pixel)
  WITH algo, n, r, m
  WITH algo, n, count(r) AS convol_size, toInteger(sum(r.factor * m.val)) AS val
  WITH n, convol_size, val, CASE algo.code[val]
    WHEN '#' THEN 1 ELSE 0 END AS new_pix
  WHERE convol_size = 9
  SET n.val = new_pix
} IN TRANSACTIONS OF 1 ROW;

UNWIND range(35,42) AS i
CALL (i) {
  MATCH (algo:Algorithm)
  MATCH (n:Pixel)-[r:NEXT_TO]->(m:Pixel)
  WITH algo, n, r, m
  WITH algo, n, count(r) AS convol_size, toInteger(sum(r.factor * m.val)) AS val
  WITH n, convol_size, val, CASE algo.code[val]
    WHEN '#' THEN 1 ELSE 0 END AS new_pix
  WHERE convol_size = 9
  SET n.val = new_pix
} IN TRANSACTIONS OF 1 ROW;

UNWIND range(43,50) AS i
CALL (i) {
  MATCH (algo:Algorithm)
  MATCH (n:Pixel)-[r:NEXT_TO]->(m:Pixel)
  WITH algo, n, r, m
  WITH algo, n, count(r) AS convol_size, toInteger(sum(r.factor * m.val)) AS val
  WITH n, convol_size, val, CASE algo.code[val]
    WHEN '#' THEN 1 ELSE 0 END AS new_pix
  WHERE convol_size = 9
  SET n.val = new_pix
} IN TRANSACTIONS OF 1 ROW;

MATCH (n:Pixel)
RETURN sum (n.val) AS part2;
