// Advent of Code 2022 - Day 24: Blizzard Basin
// https://adventofcode.com/2022/day/24
// Rewrite (2025 style): the original builds one Position node per (minute, x, y) (~10M on the real input) and
// runs a shortest path; on Relate that hits the 256 MB value limit at once and would need > 10 GB.
// Here a breadth-first flood over time: the set of reachable inner cells is a list of booleans, one per cell,
// recomputed each minute (stay or come from a neighbour, and no blizzard there at that minute). A blizzard
// never changes row/column, so cell (r, c) is hit at minute t iff the start map has '>' at (r, c - t),
// '<' at (r, c + t), 'v' at (r - t, c) or '^' at (r + t, c) (indices modulo the inner size). Waiting at the
// entrance is always allowed. Trips: top -> bottom (part 1), back to the top, then bottom again (part 2).

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l <> '']
LET h = size(lines) - 2
LET w = size(lines[0]) - 2
LET g = [l IN lines[1..h + 1] | split(substring(l, 1, w), '')]
LET n = h * w
LET res = reduce(s = {t: 0, trip: 0, reach: [i IN range(0, n - 1) | false], arrivals: []}, _ IN range(1, 5000) |
  CASE
    WHEN s.trip = 3 THEN s
    // goal cell next to the exit reached at minute t: out at t + 1, next trip starts from that exit
    WHEN (s.trip % 2 = 0 AND s.reach[n - 1]) OR (s.trip % 2 = 1 AND s.reach[0])
      THEN {t: s.t + 1, trip: s.trip + 1, reach: [i IN range(0, n - 1) | false], arrivals: s.arrivals + [s.t + 1]}
    ELSE {t: s.t + 1, trip: s.trip, arrivals: s.arrivals, reach: [i IN range(0, n - 1) |
      head([rc IN [[i / w, i % w, s.t + 1]] |
        g[rc[0]][(rc[1] - rc[2] % w + w) % w] <> '>' AND g[rc[0]][(rc[1] + rc[2]) % w] <> '<'
        AND g[(rc[0] - rc[2] % h + h) % h][rc[1]] <> 'v' AND g[(rc[0] + rc[2]) % h][rc[1]] <> '^'
        AND (s.reach[i] OR (rc[1] > 0 AND s.reach[i - 1]) OR (rc[1] < w - 1 AND s.reach[i + 1])
             OR (rc[0] > 0 AND s.reach[i - w]) OR (rc[0] < h - 1 AND s.reach[i + w])
             OR (s.trip % 2 = 0 AND i = 0) OR (s.trip % 2 = 1 AND i = n - 1))])]}
  END)
RETURN res.arrivals[0] AS part1, res.arrivals[2] AS part2;
