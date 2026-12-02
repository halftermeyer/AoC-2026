// Advent of Code 2017 - Day 3: Spiral Memory
// https://adventofcode.com/2017/day/3
// CS: Closed form on the spiral rings (part 1), spiral simulation with neighbour sums (part 2) | Graph: none

CYPHER 25
LET n = toInteger(trim($data))
// part 1: ring k is the smallest k with (2k+1)^2 >= n; it has 4 sides of 2k cells ending at (2k+1)^2
LET k0 = toInteger(ceil((sqrt(n) - 1) / 2.0))
LET k = head([c IN [k0 - 1, k0, k0 + 1] WHERE c >= 0 AND (2*c+1)*(2*c+1) >= n])
LET part1 = CASE WHEN k = 0 THEN 0 ELSE k + abs(((2*k+1)*(2*k+1) - n) % (2*k) - k) END
// part 2: moves of the spiral (segments of length 1,1,2,2,3,3,... turning right, up, left, down)
LET dirs = [[1, 0], [0, 1], [-1, 0], [0, -1]]
LET moves = reduce(acc = [], seg IN range(0, 39) | acc + [i IN range(1, seg / 2 + 1) | dirs[seg % 4]])
LET st = reduce(s = {cells: [[0, 0, 1]], x: 0, y: 0, found: null}, m IN moves |
  CASE WHEN s.found IS NOT NULL THEN s ELSE
    head([p IN [[s.x + m[0], s.y + m[1]]] |
      head([v IN [reduce(t = 0, c IN s.cells | t + CASE WHEN abs(c[0] - p[0]) <= 1 AND abs(c[1] - p[1]) <= 1 THEN c[2] ELSE 0 END)] |
        {cells: s.cells + [[p[0], p[1], v]], x: p[0], y: p[1], found: CASE WHEN v > n THEN v END}])])
  END)
LET part2 = st.found
RETURN part1, part2;
