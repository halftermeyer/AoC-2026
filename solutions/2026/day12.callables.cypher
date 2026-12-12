// Advent of Code 2026 - Day 12: Unfathomable Workshop (variant: local functions, Relate preview)
// https://adventofcode.com/2026/day/12
// $data = puzzle input. Statements end with ';' at end of line.
// Example: rooms T, t, 9, 2 (part 1 = 19472200 after eight expansions; 40 with none: levels = 1).
// @params {levels: 9}
// @example-params {levels: 9}
// @preview local-callables
// The recurrence of day12.cypher, named: doors0(g, a) measures one mundane maze from door a by breadth-first layers,
// walk(m, row, a) walks one template from its door a through rooms of the previous level, and step(m) is one level
// (every room type, every door). The answer is m[T][L -> R] after $levels steps.

// part 1
CYPHER 25
DEFINE FUNCTION doors0(g, a, port, n) {
  // layers [previous, current, steps found to each door]; the next layer = neighbours minus the last two layers
  RETURN reduce(st = [[], [port[a]], [x IN range(0, 3) | CASE WHEN x = a THEN 0 END]], k IN range(1, n * n) |
    CASE WHEN size(st[1]) = 0 THEN st ELSE
      reduce(z = null, nxt IN [reduce(nx = [], i IN st[1] | nx + [j IN [
          CASE WHEN i % n > 0 THEN i - 1 END, CASE WHEN i % n < n - 1 THEN i + 1 END, i - n, i + n]
        WHERE j >= 0 AND j < n * n AND g[j] = '.' AND NOT j IN st[0] AND NOT j IN st[1] AND NOT j IN nx])] |
        [st[1], nxt, [x IN range(0, 3) | CASE WHEN st[2][x] IS NULL AND port[x] IN nxt THEN k ELSE st[2][x] END]])
    END)[2] AS d LIMIT 1
}
DEFINE FUNCTION walk(m, row, a, port, n) {
  // ring of [cell, door entered, distance]; an expansion is [cell, door left, distance there, next row, next column]
  RETURN reduce(st = [[[port[a], a, 0]], [x IN range(0, 3) | CASE WHEN x = a THEN 0 END]], k IN range(1, 4 * n * n) |
    CASE WHEN size(st[0]) = 0 THEN st ELSE
      reduce(z = null, ex IN [reduce(xs = [], e IN st[0] | xs + [s2 IN range(0, 3)
          WHERE s2 <> e[1] AND m[row[e[0]] * 16 + e[1] * 4 + s2] IS NOT NULL |
          [e[0], s2, e[2] + m[row[e[0]] * 16 + e[1] * 4 + s2], e[0] / n + [0, -1, 0, 1][s2], e[0] % n + [-1, 0, 1, 0][s2]]])] |
        [[x IN ex WHERE x[3] >= 0 AND x[3] < n AND x[4] >= 0 AND x[4] < n | [x[3] * n + x[4], (x[1] + 2) % 4, x[2] + 1]],
         [b IN range(0, 3) | reduce(best = st[1][b], x IN ex |
           CASE WHEN x[1] = b AND x[0] = port[b] AND (best IS NULL OR x[2] < best) THEN x[2] ELSE best END)]])
    END)[1] AS d LIMIT 1
}
DEFINE FUNCTION step(m, tpl, port, n) {
  RETURN reduce(acc = [], row IN tpl | acc + reduce(acc2 = [], a IN range(0, 3) | acc2 + walk(m, row, a, port, n))) AS m2
    LIMIT 1
}
LET blocks = [b IN split($data, 'Room "') WHERE trim(b) <> '']
LET ns = reduce(s = '', b IN blocks | s + split(b, '')[0])
LET rooms = [b IN blocks | [l IN split(b, '\n')[1..] WHERE trim(l) <> '' | trim(l)]]
LET n = size(rooms[0]) / 2
LET c = n / 2
LET tpl = [r IN rooms | reduce(z = [], l IN r[0..n] | z + [ch IN split(l, '') | size(split(ns, ch)[0])])]
LET mun = [r IN rooms | reduce(z = [], l IN r[n..] | z + split(l, ''))]
// the door cells L, U, R, D
LET port = [c * n, c, c * n + n - 1, (n - 1) * n + c]
LET m0 = reduce(acc = [], g IN mun | acc + reduce(acc2 = [], a IN range(0, 3) | acc2 + doors0(g, a, port, n)))
LET m = reduce(m = m0, lv IN range(1, $levels) | step(m, tpl, port, n))
RETURN m[size(split(ns, 'T')[0]) * 16 + 2] AS part1;
