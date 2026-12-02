// Advent of Code 2021 - Day 23: Amphipod
// https://adventofcode.com/2021/day/23
// Shortest-energy search over burrow states, one node per state: key = the 11 hallway cells then each room top to
// bottom (rooms of depth 2 in part 1, 4 in part 2 with the two folded lines inserted). Moves follow the rules:
// a room's top amphipod (if the room still holds a stranger) to a hallway cell that is not a door, or a hallway
// amphipod straight into its own room when that room holds only its kind. Label-correcting rounds (Bellman-Ford
// on the frontier): a state whose energy drops is expanded again in the next round; states that already cost as
// much as the best goal found are dropped.
// Example: the puzzle's burrow (part 1 = 12521, part 2 = 44169).

CREATE INDEX p1_key IF NOT EXISTS FOR (s:P1) ON (s.key);

CREATE INDEX p1_round IF NOT EXISTS FOR (s:P1) ON (s.round);

CREATE INDEX p2_key IF NOT EXISTS FOR (s:P2) ON (s.key);

CREATE INDEX p2_round IF NOT EXISTS FOR (s:P2) ON (s.round);

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l CONTAINS 'A' OR l CONTAINS 'B' OR l CONTAINS 'C' OR l CONTAINS 'D']
LET rows = [l IN lines[0..1] + [] + lines[1..] | [ch IN split(l, '') WHERE ch IN ['A', 'B', 'C', 'D']]]
CREATE (s:P1 {key: '...........' + reduce(t = '', i IN range(0, 3) | t + reduce(u = '', row IN rows | u + row[i])),
               dist: 0, round: 0})
RETURN s.key AS start_1;

// part 1: label-correcting search by rounds: round r expands the states whose energy was lowered in round r
// (a state is its 11 hallway cells then the 4 rooms, top to bottom); states as costly as the goal are dropped
CYPHER 25
UNWIND range(0, 1_000_000) AS r
CALL (r) {
  OPTIONAL MATCH (s:P1 {round: r})
  WITH collect(s) AS ss
  WITH ss, CASE size(ss) WHEN 0 THEN 1 / 0 ELSE 0 END AS go, (size(ss[0].key) - 11) / 4 AS D
  LET goal = '...........' + reduce(t = '', i IN range(0, 3) | t + reduce(u = '', d IN range(1, D) | u + substring('ABCD', i, 1)))
  OPTIONAL MATCH (g:P1 {key: goal})
  WITH ss, D, coalesce(g.dist, 1_000_000_000) AS best
  UNWIND ss AS s
  WITH D, best, s.key AS k, s.dist AS dist, substring(s.key, 0, 11) AS hall
  WHERE dist < best
  // room -> hallway: the top amphipod of a room that still holds a stranger, to a free hallway cell (not a door)
  LET outs = coll.flatten([i IN range(0, 3) |
    [rs IN [substring(k, 11 + i * D, D)] |
      [nd IN [size(rs) - size(replace(rs, '.', ''))]
       WHERE nd < D AND replace(substring(rs, nd), substring('ABCD', i, 1), '') <> '' |
        [h IN [0, 1, 3, 5, 7, 9, 10]
         WHERE replace(substring(hall, CASE WHEN h < 2 + 2 * i THEN h ELSE 2 + 2 * i END, abs(h - 2 - 2 * i) + 1), '.', '') = '' |
          [c IN [substring(rs, nd, 1)] |
            [substring(k, 0, h) + c + substring(k, h + 1, 11 + i * D + nd - h - 1) + '.' + substring(k, 11 + i * D + nd + 1),
             (nd + 1 + abs(h - 2 - 2 * i)) * [1, 10, 100, 1000][string.indexOf('ABCD', c)]]][0]]]]], 3)
  // hallway -> room: to its own room when that room holds no stranger and the way is free
  LET ins = coll.flatten([h IN range(0, 10) WHERE substring(hall, h, 1) <> '.' |
    [c IN [substring(hall, h, 1)] |
      [ci IN [string.indexOf('ABCD', c)] |
        [rs IN [substring(k, 11 + ci * D, D)]
         WHERE replace(replace(rs, '.', ''), c, '') = ''
           AND replace(CASE WHEN h < 2 + 2 * ci THEN substring(hall, h + 1, 2 + 2 * ci - h) ELSE substring(hall, 2 + 2 * ci, h - 2 - 2 * ci) END, '.', '') = '' |
          [nd IN [size(rs) - size(replace(rs, '.', ''))] |
            [substring(k, 0, h) + '.' + substring(k, h + 1, 11 + ci * D + nd - 1 - h - 1) + c + substring(k, 11 + ci * D + nd),
             (abs(h - 2 - 2 * ci) + nd) * [1, 10, 100, 1000][ci]]][0]]]]], 3)
  UNWIND outs + ins AS m
  WITH best, m[0] AS key, min(dist + m[1]) AS nd
  WHERE nd < best
  MERGE (t:P1 {key: key})
    ON CREATE SET t.dist = nd + 1  // a new state: the SET below gives it its energy
  WITH t, nd WHERE nd < t.dist
  SET t.dist = nd, t.round = r + 1
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

MATCH (s:P1 {round: 0})
LET goal = '...........' + reduce(t = '', i IN range(0, 3) |
  t + reduce(u = '', d IN range(1, (size(s.key) - 11) / 4) | u + substring('ABCD', i, 1)))
MATCH (g:P1 {key: goal})
RETURN g.dist AS part1;

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l CONTAINS 'A' OR l CONTAINS 'B' OR l CONTAINS 'C' OR l CONTAINS 'D']
LET rows = [l IN lines[0..1] + ['  #D#C#B#A#', '  #D#B#A#C#'] + lines[1..] | [ch IN split(l, '') WHERE ch IN ['A', 'B', 'C', 'D']]]
CREATE (s:P2 {key: '...........' + reduce(t = '', i IN range(0, 3) | t + reduce(u = '', row IN rows | u + row[i])),
               dist: 0, round: 0})
RETURN s.key AS start_2;

// part 2: label-correcting search by rounds: round r expands the states whose energy was lowered in round r
// (a state is its 11 hallway cells then the 4 rooms, top to bottom); states as costly as the goal are dropped
CYPHER 25
UNWIND range(0, 1_000_000) AS r
CALL (r) {
  OPTIONAL MATCH (s:P2 {round: r})
  WITH collect(s) AS ss
  WITH ss, CASE size(ss) WHEN 0 THEN 1 / 0 ELSE 0 END AS go, (size(ss[0].key) - 11) / 4 AS D
  LET goal = '...........' + reduce(t = '', i IN range(0, 3) | t + reduce(u = '', d IN range(1, D) | u + substring('ABCD', i, 1)))
  OPTIONAL MATCH (g:P2 {key: goal})
  WITH ss, D, coalesce(g.dist, 1_000_000_000) AS best
  UNWIND ss AS s
  WITH D, best, s.key AS k, s.dist AS dist, substring(s.key, 0, 11) AS hall
  WHERE dist < best
  // room -> hallway: the top amphipod of a room that still holds a stranger, to a free hallway cell (not a door)
  LET outs = coll.flatten([i IN range(0, 3) |
    [rs IN [substring(k, 11 + i * D, D)] |
      [nd IN [size(rs) - size(replace(rs, '.', ''))]
       WHERE nd < D AND replace(substring(rs, nd), substring('ABCD', i, 1), '') <> '' |
        [h IN [0, 1, 3, 5, 7, 9, 10]
         WHERE replace(substring(hall, CASE WHEN h < 2 + 2 * i THEN h ELSE 2 + 2 * i END, abs(h - 2 - 2 * i) + 1), '.', '') = '' |
          [c IN [substring(rs, nd, 1)] |
            [substring(k, 0, h) + c + substring(k, h + 1, 11 + i * D + nd - h - 1) + '.' + substring(k, 11 + i * D + nd + 1),
             (nd + 1 + abs(h - 2 - 2 * i)) * [1, 10, 100, 1000][string.indexOf('ABCD', c)]]][0]]]]], 3)
  // hallway -> room: to its own room when that room holds no stranger and the way is free
  LET ins = coll.flatten([h IN range(0, 10) WHERE substring(hall, h, 1) <> '.' |
    [c IN [substring(hall, h, 1)] |
      [ci IN [string.indexOf('ABCD', c)] |
        [rs IN [substring(k, 11 + ci * D, D)]
         WHERE replace(replace(rs, '.', ''), c, '') = ''
           AND replace(CASE WHEN h < 2 + 2 * ci THEN substring(hall, h + 1, 2 + 2 * ci - h) ELSE substring(hall, 2 + 2 * ci, h - 2 - 2 * ci) END, '.', '') = '' |
          [nd IN [size(rs) - size(replace(rs, '.', ''))] |
            [substring(k, 0, h) + '.' + substring(k, h + 1, 11 + ci * D + nd - 1 - h - 1) + c + substring(k, 11 + ci * D + nd),
             (abs(h - 2 - 2 * ci) + nd) * [1, 10, 100, 1000][ci]]][0]]]]], 3)
  UNWIND outs + ins AS m
  WITH best, m[0] AS key, min(dist + m[1]) AS nd
  WHERE nd < best
  MERGE (t:P2 {key: key})
    ON CREATE SET t.dist = nd + 1  // a new state: the SET below gives it its energy
  WITH t, nd WHERE nd < t.dist
  SET t.dist = nd, t.round = r + 1
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

MATCH (s:P2 {round: 0})
LET goal = '...........' + reduce(t = '', i IN range(0, 3) |
  t + reduce(u = '', d IN range(1, (size(s.key) - 11) / 4) | u + substring('ABCD', i, 1)))
MATCH (g:P2 {key: goal})
RETURN g.dist AS part2;
