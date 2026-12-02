// Advent of Code 2022 - Day 25: Full of Hot Air  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/25
// Port: LOAD CSV -> split($data, '\n'); apoc.periodic.iterate(DETACH DELETE) -> CALL IN TRANSACTIONS;
// apoc.periodic.commit -> fixed-point loop. The original body returns the work LEFT (toProcess), so the
// "nothing left" test comes first (the 1/0 loop rolls back its last round, periodic.commit commits it).
// Day 25 has no part 2.

CREATE INDEX Snafu_snafu_decimal
IF NOT EXISTS
FOR (s:Snafu) ON (s.snafu, s.decimal);

MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 10000 ROWS;

WITH {`=`:-2, `-`:-1, `0`:0, `1`:1,`2`:2} AS syms
UNWIND split($data, '\n') AS line
WITH split(line, "") AS num, syms
WITH [x IN num | syms[x]] AS num
WITH reduce (acc = 0, n in num | acc * 5 + n) AS num
WITH sum(num) AS total
CREATE (:Total {decimal:total, toProcess:total, snafu:""});

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (t:Total)
  WITH t.toProcess AS limit
  WITH CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
  WITH [{sym:"0", val:0},{sym:"1", val:1},{sym:"2", val:2},
    {sym:"=", val:-2},{sym:"-", val:-1}] AS syms
  MATCH (t:Total)
  WITH t, t.toProcess % 5 AS mod, syms
  WITH  (t.toProcess - syms[mod].val)/5 AS new_toProcess,
    syms[mod].sym+t.snafu AS new_snafu, t
  SET t.toProcess = new_toProcess, t.snafu = new_snafu
  WITH t.toProcess AS limit
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS digits;

MATCH (t:Total) RETURN t.snafu AS part1;
