// Advent of Code 2022 - Day 10: Cathode-Ray Tube  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/10
// Port: LOAD CSV + linenumber() -> UNWIND range over split($data, '\n') (id = index + 1);
// apoc.nodes.link -> UNWIND range + CREATE; apoc.periodic.commit -> fixed-point loop; apoc.text.join -> string.join.
// Part 2 answer is the CRT picture (8 capital letters to read), as in the original.
// @params {wide: 40, high: 6}
// @example-params {wide: 40, high: 6}

MATCH (n) DETACH DELETE n;

CREATE INDEX instr_id
IF NOT EXISTS
FOR (i:Instr) ON (i.id);

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines)-1) AS ix
WITH split(lines[ix], ' ') AS instr, ix + 1 AS id
WHERE size(instr) = 1
CREATE (:Instr:Noop {id:id, cycles_taken:1, addX:0});

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines)-1) AS ix
WITH split(lines[ix], ' ') AS instr, ix + 1 AS id
WHERE size(instr) = 2
CREATE (:Instr:AddX
    {id:id, cycles_taken:2, addX:toInteger(instr[1])});

CREATE (:Instr:Noop:Processed {id:0, cycles_taken:1, addX:0, from_cycle: 0, to_cycle:0, X:1});

MATCH (i:Instr)
WITH i, i.id AS id ORDER BY id
WITH collect(i) AS instrs
UNWIND range(0, size(instrs)-2) AS ix
WITH instrs[ix] AS a, instrs[ix+1] AS b
CREATE (a)-[:NEXT]->(b);

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (prev:Instr&Processed)-[:NEXT]->(instr:Instr&!Processed)
  SET
    instr.from_cycle = prev.to_cycle + 1,
    instr.to_cycle = prev.to_cycle + instr.cycles_taken,
    instr.X = prev.X + prev.addX,
    instr:Processed
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

UNWIND [20, 60, 100, 140, 180, 220] AS cycle
MATCH (i:Instr WHERE i.from_cycle <= cycle <= i.to_cycle)
WITH cycle, i.X AS X, cycle * i.X AS sigStrength
RETURN sum(sigStrength) AS part1;

// ---------- Part 2 ----------
MATCH (i:Instr)
SET i.sprite = [i.X - 1, i.X, i.X + 1];

CYPHER 25
UNWIND range(1, $high * $wide) AS cycle
WITH cycle, cycle - 1 AS pix
WITH cycle, pix, pix / $wide AS row, pix % $wide AS col
MATCH (i:Instr WHERE i.from_cycle <= cycle <= i.to_cycle)
WITH cycle, row, col, i.sprite AS sprite, i.id AS id, i.X AS X, i.addX AS addX
WITH cycle, row, col, col IN sprite AS lit
WITH row, collect(lit) AS row_pix
WITH row, [isLit IN row_pix | CASE isLit WHEN true THEN "#" ELSE " " END] AS row_pix
WITH row, string.join(row_pix, "") AS row_pix
WITH collect(row_pix) AS screen_pix
RETURN string.join(screen_pix, "\n") AS part2;
