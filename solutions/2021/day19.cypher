// Advent of Code 2021 - Day 19: Beacon Scanner
// https://adventofcode.com/2021/day/19
// One :Scanner node per report (beacons as a flat [x, y, z, ...] list). Candidate overlaps come from fingerprints:
// two scanners that share at least 66 (= 12 choose 2) squared beacon-to-beacon distances. Then a breadth-first
// alignment from scanner 0 (fixed-point loop): every scanner placed in round r tries its unplaced candidates under
// the 24 rotations; the offset a - R(b) shared by >= 12 beacon pairs gives the rotation and the scanner position,
// and the scanner's beacons are stored in scanner 0's frame.
// Example: the 5-scanner report of the puzzle (part 1 = 79, part 2 = 3621).

CREATE INDEX scanner_id IF NOT EXISTS FOR (s:Scanner) ON (s.id);

CREATE INDEX scanner_round IF NOT EXISTS FOR (s:Scanner) ON (s.round);

CYPHER 25
LET blocks = [b IN split($data, '\n\n') WHERE trim(b) <> '']
UNWIND range(0, size(blocks) - 1) AS id
LET lines = [l IN split(blocks[id], '\n') WHERE l CONTAINS ',']
CREATE (s:Scanner {id: id, raw: coll.flatten([l IN lines | [x IN split(l, ',') | toInteger(x)]])})
SET s.round = CASE id WHEN 0 THEN 0 END,
    s.abs = CASE id WHEN 0 THEN s.raw END,
    s.pos = CASE id WHEN 0 THEN [0, 0, 0] END
RETURN count(*) AS scanners;

// fingerprints: squared distances between the beacons of one scanner; scanners sharing >= 66 are candidates
CYPHER 25
MATCH (s:Scanner)
LET n = size(s.raw) / 3
UNWIND range(0, n - 2) AS a
UNWIND range(a + 1, n - 1) AS b
WITH s.id AS id, reduce(t = 0, k IN range(0, 2) | t + (s.raw[3 * a + k] - s.raw[3 * b + k]) * (s.raw[3 * a + k] - s.raw[3 * b + k])) AS d
WITH d, collect(DISTINCT id) AS ids
UNWIND ids AS x
UNWIND ids AS y
WITH x, y WHERE x <> y
WITH x, y, count(*) AS shared WHERE shared >= 66
WITH x, collect(y) AS cand
MATCH (s:Scanner {id: x})
SET s.cand = cand
RETURN count(*) AS with_candidates;

// breadth-first alignment: round r places the candidates of the scanners placed in round r
CYPHER 25
UNWIND range(0, 1_000_000) AS r
CALL (r) {
  OPTIONAL MATCH (i:Scanner {round: r})
  WITH collect(i) AS frontier
  WITH frontier, CASE size(frontier) WHEN 0 THEN 1 / 0 ELSE 0 END AS go
  // the 24 rotations: an axis permutation and signs whose product is the permutation's parity
  LET rots = coll.flatten([p IN [[0, 1, 2, 1], [1, 2, 0, 1], [2, 0, 1, 1], [0, 2, 1, -1], [2, 1, 0, -1], [1, 0, 2, -1]] |
    [sg IN [[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1], [-1, -1, -1], [-1, 1, 1], [1, -1, 1], [1, 1, -1]]
     WHERE sg[0] * sg[1] * sg[2] = p[3] | [p[0], p[1], p[2], sg[0], sg[1], sg[2]]]])
  UNWIND frontier AS i
  MATCH (j:Scanner) WHERE j.id IN i.cand AND j.round IS NULL
  UNWIND rots AS R
  UNWIND range(0, size(i.abs) / 3 - 1) AS a
  UNWIND range(0, size(j.raw) / 3 - 1) AS b
  WITH j, R, [k IN range(0, 2) | i.abs[3 * a + k] - R[3 + k] * j.raw[3 * b + R[k]]] AS t, count(*) AS c
  WHERE c >= 12
  WITH j, head(collect([R, t])) AS m
  LET R = m[0]
  LET t = m[1]
  SET j.round = r + 1,
      j.pos = t,
      j.abs = coll.flatten([b IN range(0, size(j.raw) / 3 - 1) |
                [k IN range(0, 2) | t[k] + R[3 + k] * j.raw[3 * b + R[k]]]])
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
MATCH (s:Scanner WHERE s.abs IS NOT NULL)
UNWIND range(0, size(s.abs) / 3 - 1) AS b
WITH count(DISTINCT s.abs[3 * b .. 3 * b + 3]) AS part1, count(DISTINCT s) AS placed
MATCH (x:Scanner WHERE x.pos IS NOT NULL), (y:Scanner WHERE y.pos IS NOT NULL)
RETURN part1, max(reduce(t = 0, k IN range(0, 2) | t + abs(x.pos[k] - y.pos[k]))) AS part2, placed;
