// Advent of Code 2020 - Day 24: Lobby Layout
// https://adventofcode.com/2020/day/24
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 10, part 2 = 2208.
// Axial hex coordinates (q, r): e = (1, 0), w = (-1, 0), ne = (1, -1), nw = (0, -1), se = (0, 1), sw = (-1, 1),
// a tile is the integer key (q + 512) * 2048 + (r + 512), so a neighbour key is key + offset.
// Part 1: a tile is black when it is flipped an odd number of times. Part 2: 100 days of the hex life
// game, one per transaction: each black tile contributes 100 to itself and 1 to its 6 neighbours, so a
// tile is black next day when the sum is 2 (white, 2 black neighbours), 101 or 102 (black, 1 or 2).

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE trim(l) <> '' |
  replace(replace(replace(replace(trim(l), 'ne', 'A'), 'nw', 'B'), 'se', 'C'), 'sw', 'D')] AS path
LET cnt = [c IN ['e', 'w', 'A', 'B', 'C', 'D'] | size(path) - size(replace(path, c, ''))]
WITH (cnt[0] - cnt[1] + cnt[2] - cnt[5] + 512) * 2048 + (cnt[4] + cnt[5] - cnt[2] - cnt[3] + 512) AS tile,
     count(*) AS flips
FILTER flips % 2 = 1
WITH collect(tile) AS black
CREATE (:Floor {black: black, part1: size(black), day: 0});

CYPHER 25
UNWIND range(1, 100) AS day
CALL (day) {
  MATCH (f:Floor)
  CALL (f) {
    UNWIND f.black AS t
    UNWIND [0, 2048, -2048, 2048 - 1, -1, 1, -2048 + 1] AS o
    WITH t + o AS k, sum(CASE o WHEN 0 THEN 100 ELSE 1 END) AS s
    FILTER s IN [2, 101, 102]
    RETURN collect(k) AS next
  }
  SET f.black = next, f.day = day
} IN TRANSACTIONS OF 1 ROW;

CYPHER 25
MATCH (f:Floor)
RETURN f.part1 AS part1, size(f.black) AS part2;
