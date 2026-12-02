// Advent of Code 2024 - Day 11: Plutonian Pebbles
// https://adventofcode.com/2024/day/11
// $data = puzzle input. Statements end with ';' at end of line.
// Order does not matter, so only the number of stones per engraved value is kept: one (:Stone {v, c}) node per
// value ever seen (a few thousand), c = how many stones carry it now. A blink sums the counts of every value's
// children into n (MERGE creates new values), then moves n into c. 25 blinks for part 1, 50 more for part 2.

CREATE INDEX stone_v IF NOT EXISTS FOR (s:Stone) ON (s.v);

CYPHER 25
UNWIND [t IN split(trim($data), ' ') WHERE t <> ''] AS t
WITH toInteger(t) AS v, count(*) AS c
CREATE (:Stone {v: v, c: c})
RETURN count(*) AS values;

CYPHER 25
UNWIND range(1, 25) AS i
CALL (i) {
  MATCH (s:Stone) WHERE s.c > 0
  WITH s, toString(s.v) AS str
  UNWIND CASE WHEN s.v = 0 THEN [1]
              WHEN size(str) % 2 = 0 THEN [toInteger(left(str, size(str) / 2)), toInteger(substring(str, size(str) / 2))]
              ELSE [s.v * 2024] END AS w
  WITH w, sum(s.c) AS c
  MERGE (t:Stone {v: w})
  SET t.n = c
  WITH count(*) AS done
  MATCH (s:Stone)
  SET s.c = coalesce(s.n, 0), s.n = null
} IN TRANSACTIONS OF 1 ROW;

// part 1
CYPHER 25
MATCH (s:Stone)
RETURN sum(s.c) AS part1;

CYPHER 25
UNWIND range(1, 50) AS i
CALL (i) {
  MATCH (s:Stone) WHERE s.c > 0
  WITH s, toString(s.v) AS str
  UNWIND CASE WHEN s.v = 0 THEN [1]
              WHEN size(str) % 2 = 0 THEN [toInteger(left(str, size(str) / 2)), toInteger(substring(str, size(str) / 2))]
              ELSE [s.v * 2024] END AS w
  WITH w, sum(s.c) AS c
  MERGE (t:Stone {v: w})
  SET t.n = c
  WITH count(*) AS done
  MATCH (s:Stone)
  SET s.c = coalesce(s.n, 0), s.n = null
} IN TRANSACTIONS OF 1 ROW;

// part 2
CYPHER 25
MATCH (s:Stone)
RETURN sum(s.c) AS part2;
