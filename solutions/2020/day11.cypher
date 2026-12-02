// Advent of Code 2020 - Day 11: Seating System
// https://adventofcode.com/2020/day/11
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 37, part 2 = 26.

CYPHER 25
LET g = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET R = size(g)
LET C = size(g[0])
// seat number of each cell (-1 for floor): seats counted row by row
LET rowSeats = [row IN g | size([c IN range(0, C - 1) WHERE substring(row, c, 1) = 'L'])]
LET rowStart = reduce(acc = [0], n IN rowSeats | acc + (acc[-1] + n))
LET seatOf = [r IN range(0, R - 1) |
  reduce(acc = {k: rowStart[r], ids: []}, c IN range(0, C - 1) |
    CASE WHEN substring(g[r], c, 1) = 'L' THEN {k: acc.k + 1, ids: acc.ids + acc.k}
    ELSE {k: acc.k, ids: acc.ids + (-1)} END).ids]
LET seats = coll.flatten([r IN range(0, R - 1) | [c IN range(0, C - 1) WHERE seatOf[r][c] >= 0 | [r, c]]], 1)
LET dirs = [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]]
// part 1 neighbours: adjacent seats. Part 2: first seat seen in each direction (only steps inside the grid)
LET nb1 = [s IN seats | [d IN dirs
  WHERE 0 <= s[0] + d[0] < R AND 0 <= s[1] + d[1] < C AND seatOf[s[0] + d[0]][s[1] + d[1]] >= 0 |
  seatOf[s[0] + d[0]][s[1] + d[1]]]]
LET nb2 = [s IN seats | [v IN [d IN dirs |
  head([t IN range(1, coll.min([
      CASE d[0] WHEN 1 THEN R - 1 - s[0] WHEN -1 THEN s[0] ELSE R + C END,
      CASE d[1] WHEN 1 THEN C - 1 - s[1] WHEN -1 THEN s[1] ELSE R + C END]))
    WHERE seatOf[s[0] + t * d[0]][s[1] + t * d[1]] >= 0 | seatOf[s[0] + t * d[0]][s[1] + t * d[1]]])] WHERE v IS NOT NULL]]
LET S = size(seats)
// rounds until nothing changes; state {occ: one boolean per seat, done}. The inner one-element reduce
// binds the next generation to a name (nxt) so it can be compared with the current one.
LET p1 = reduce(st = {occ: [k IN range(0, S - 1) | false], done: false}, round IN range(1, 1000) |
  CASE WHEN st.done THEN st ELSE
    reduce(x = null, nxt IN [[k IN range(0, S - 1) | CASE WHEN st.occ[k]
        THEN size([j IN nb1[k] WHERE st.occ[j]]) < 4
        ELSE none(j IN nb1[k] WHERE st.occ[j]) END]] |
      {occ: nxt, done: nxt = st.occ})
  END)
LET p2 = reduce(st = {occ: [k IN range(0, S - 1) | false], done: false}, round IN range(1, 1000) |
  CASE WHEN st.done THEN st ELSE
    reduce(x = null, nxt IN [[k IN range(0, S - 1) | CASE WHEN st.occ[k]
        THEN size([j IN nb2[k] WHERE st.occ[j]]) < 5
        ELSE none(j IN nb2[k] WHERE st.occ[j]) END]] |
      {occ: nxt, done: nxt = st.occ})
  END)
RETURN size([o IN p1.occ WHERE o]) AS part1,
       size([o IN p2.occ WHERE o]) AS part2;
