// Advent of Code 2026 - Day 12: Unfathomable Workshop
// https://adventofcode.com/2026/day/12
// $data = puzzle input. Statements end with ';' at end of line.
// Example: rooms T, t, 9, 2 (part 1 = 19472200 after eight expansions; 40 with none: levels = 1).
// @params {levels: 9}
// @example-params {levels: 9}
// Variants: day12.graph.cypher (doors as nodes, each route found as ANY SHORTEST),
// day12.callables.cypher (the same recurrence with local functions, Relate preview).

// part 1: the final map is 19^10 cells wide, so it is never built. Every room has one door in the middle of each
// side (L, U, R, D), and a room deployed k levels deep behaves like a mundane room with the same 4 doors: the
// recurrence carries, per room type and level, the 4 x 4 matrix of door-to-door distances (null when walls cut them).
// - level 0: a breadth-first search on the mundane 19 x 19 grid from each door, by layers: in an unweighted graph
//   the next layer is the current layer's neighbours minus the current and previous layers, so no visited set;
// - level k: the template is a 19 x 19 grid of rooms of level k - 1, a door of the template is the door of its
//   middle border room. A route enters a sub-room by one door and leaves it by another (inside, the direct
//   distance is the shortest: it is a shortest-path metric), then takes 1 step into the next room. In the puzzle's
//   templates the rooms reachable from a door form a tree, so each route is unique and the walk from a door is a
//   ring expansion that never needs to look back: each state [cell, door entered, distance] expands to the other
//   connected doors of its room, then across.
// The answer is room T's distance from its left door to its right door at the last level.
LET blocks = [b IN split($data, 'Room "') WHERE trim(b) <> '']
LET ns = reduce(s = '', b IN blocks | s + split(b, '')[0])
LET rooms = [b IN blocks | [l IN split(b, '\n')[1..] WHERE trim(l) <> '' | trim(l)]]
LET n = size(rooms[0]) / 2
LET c = n / 2
// a room name becomes its index: the length of the names before it
LET tpl = [r IN rooms | reduce(z = [], l IN r[0..n] | z + [ch IN split(l, '') | size(split(ns, ch)[0])])]
LET mun = [r IN rooms | reduce(z = [], l IN r[n..] | z + split(l, ''))]
// the door cells L, U, R, D, and the step out of each door
LET port = [c * n, c, c * n + n - 1, (n - 1) * n + c]
LET dr = [0, -1, 0, 1]
LET dc = [-1, 0, 1, 0]
// level 0: m[g * 16 + a * 4 + b] = steps from door a to door b of mundane room g; state [previous, layer, found]
LET m0 = reduce(acc = [], g IN mun | acc + reduce(acc2 = [], a IN range(0, 3) |
  acc2 + reduce(st = [[], [port[a]], [x IN range(0, 3) | CASE WHEN x = a THEN 0 END]], k IN range(1, n * n) |
    CASE WHEN size(st[1]) = 0 THEN st ELSE
      reduce(z = null, nxt IN [reduce(nx = [], i IN st[1] | nx + [j IN [
          CASE WHEN i % n > 0 THEN i - 1 END, CASE WHEN i % n < n - 1 THEN i + 1 END, i - n, i + n]
        WHERE j >= 0 AND j < n * n AND g[j] = '.' AND NOT j IN st[0] AND NOT j IN st[1] AND NOT j IN nx])] |
        [st[1], nxt, [x IN range(0, 3) | CASE WHEN st[2][x] IS NULL AND port[x] IN nxt THEN k ELSE st[2][x] END]])
    END)[2]))
// levels 1..: the walk from door a of template t; state [ring of [cell, door entered, distance], found]; an
// expansion is [cell, door left, distance at that door, next row, next column]
LET m = reduce(m = m0, lv IN range(1, $levels) |
  reduce(acc = [], t IN range(0, size(tpl) - 1) | acc + reduce(acc2 = [], a IN range(0, 3) | acc2 +
    reduce(st = [[[port[a], a, 0]], [x IN range(0, 3) | CASE WHEN x = a THEN 0 END]], k IN range(1, 4 * n * n) |
      CASE WHEN size(st[0]) = 0 THEN st ELSE
        reduce(z = null, ex IN [reduce(xs = [], e IN st[0] | xs + [s2 IN range(0, 3)
            WHERE s2 <> e[1] AND m[tpl[t][e[0]] * 16 + e[1] * 4 + s2] IS NOT NULL |
            [e[0], s2, e[2] + m[tpl[t][e[0]] * 16 + e[1] * 4 + s2], e[0] / n + dr[s2], e[0] % n + dc[s2]]])] |
          [[x IN ex WHERE x[3] >= 0 AND x[3] < n AND x[4] >= 0 AND x[4] < n | [x[3] * n + x[4], (x[1] + 2) % 4, x[2] + 1]],
           [b IN range(0, 3) | reduce(best = st[1][b], x IN ex |
             CASE WHEN x[1] = b AND x[0] = port[b] AND (best IS NULL OR x[2] < best) THEN x[2] ELSE best END)]])
      END)[1])))
RETURN m[size(split(ns, 'T')[0]) * 16 + 2] AS part1;
