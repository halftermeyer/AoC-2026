// Advent of Code 2020 - Day 12: Rain Risk
// https://adventofcode.com/2020/day/12
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 25, part 2 = 286.

CYPHER 25
LET ins = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [left(trim(l), 1), toInteger(substring(trim(l), 1))]]
// part 1: state [x (east), y (north), dx, dy] with (dx, dy) the unit heading. Part 2: (dx, dy) is the waypoint.
// L/R turn the vector by quarter turns, all counted as left turns: (dx, dy) -> (-dy, dx).
// N/S/E/W move the ship (part 1) or the waypoint (part 2); F moves the ship v times along the vector.
LET turn = [i IN ins | CASE i[0] WHEN 'L' THEN (i[1] / 90) % 4 WHEN 'R' THEN (4 - (i[1] / 90) % 4) % 4 ELSE 0 END]
LET runs = [part IN [1, 2] |
  reduce(s = CASE part WHEN 1 THEN [0, 0, 1, 0] ELSE [0, 0, 10, 1] END, k IN range(0, size(ins) - 1) |
    CASE ins[k][0]
      WHEN 'F' THEN [s[0] + ins[k][1] * s[2], s[1] + ins[k][1] * s[3], s[2], s[3]]
      WHEN 'L', 'R' THEN reduce(t = s, q IN range(1, turn[k]) | [t[0], t[1], -t[3], t[2]])
      ELSE reduce(t = null, m IN [CASE ins[k][0] WHEN 'N' THEN [0, 1] WHEN 'S' THEN [0, -1]
                                   WHEN 'E' THEN [1, 0] ELSE [-1, 0] END] |
        CASE part WHEN 1 THEN [s[0] + ins[k][1] * m[0], s[1] + ins[k][1] * m[1], s[2], s[3]]
        ELSE [s[0], s[1], s[2] + ins[k][1] * m[0], s[3] + ins[k][1] * m[1]] END)
    END)]
RETURN abs(runs[0][0]) + abs(runs[0][1]) AS part1,
       abs(runs[1][0]) + abs(runs[1][1]) AS part2;
