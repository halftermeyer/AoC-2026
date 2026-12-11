// Advent of Code 2026 - Day 11: Sprawling Warehouse
// https://adventofcode.com/2026/day/11
// $data = puzzle input. Statements end with ';' at end of line.
// Example: item 2026 (part 1 = 3545); 40 location IDs give item 2026 (part 2 = 40).
// Variants: day11.graph.cypher (the program as a chain of instruction nodes, walked as one path),
// day11.callables.cypher (one step as a local function, Relate preview).

// part 1: every line is parsed once into four integers [sub, x, cond, y]: sub = 1 for acc = X - acc, cond = -1 for
// "if acc < Y", 1 for "if acc > Y", 0 without a condition. Then one reduce runs the program from top to bottom.
LET prog = [l IN split($data, '\n') WHERE l <> '' |
  reduce(z = null, t IN [split(l, ' ')] |
    [CASE t[2] WHEN 'acc' THEN 0 ELSE 1 END,
     toInteger(CASE t[2] WHEN 'acc' THEN t[4] ELSE t[2] END),
     CASE WHEN size(t) < 6 THEN 0 WHEN t[size(t) - 2] = '<' THEN -1 ELSE 1 END,
     CASE WHEN size(t) < 6 THEN 0 ELSE toInteger(t[size(t) - 1]) END])]
RETURN reduce(a = 2026, p IN prog |
  CASE WHEN p[2] = -1 AND a >= p[3] OR p[2] = 1 AND a <= p[3] THEN a
       WHEN p[0] = 0 THEN a + p[1]
       ELSE p[1] - a END) AS part1;

// part 2: count every location ID the program sends to 2026. The IDs are unbounded, so they are never enumerated.
// Instead the reduce carries cnt(v) = how many starting IDs put the accumulator on v, a step function kept as
// disjoint [lo, hi, k] segments (everything from -10^17 to 10^17 starts at k = 1, far beyond any reachable shift).
// Each instruction is a bijection on the values where it runs (a shift, or a mirror for X - acc), and leaves the
// others alone, so a segment splits at the threshold into a part that stays and a part that moves. Moved parts can
// land on kept ones, and the counts add up: a sweep over the sorted segment ends rebuilds the step function, merging
// neighbours with equal counts. That keeps it to about a hundred segments. The answer is cnt(2026) at the end.
LET prog = [l IN split($data, '\n') WHERE l <> '' |
  reduce(z = null, t IN [split(l, ' ')] |
    [CASE t[2] WHEN 'acc' THEN 0 ELSE 1 END,
     toInteger(CASE t[2] WHEN 'acc' THEN t[4] ELSE t[2] END),
     CASE WHEN size(t) < 6 THEN 0 WHEN t[size(t) - 2] = '<' THEN -1 ELSE 1 END,
     CASE WHEN size(t) < 6 THEN 0 ELSE toInteger(t[size(t) - 1]) END])]
LET cnt = reduce(f = [[-100000000000000000, 100000000000000000, 1]], p IN prog |
  // the pieces: [lo, hi, k, runs]; a piece that runs is shifted or mirrored
  reduce(z = null, pieces IN [reduce(acc = [], s IN f | acc + [q IN [
      [CASE WHEN p[2] = 1 AND s[0] <= p[3] THEN p[3] + 1 ELSE s[0] END,
       CASE WHEN p[2] = -1 AND s[1] >= p[3] THEN p[3] - 1 ELSE s[1] END, s[2], 1],
      [CASE WHEN p[2] = -1 AND s[0] < p[3] THEN p[3] ELSE s[0] END,
       CASE WHEN p[2] = 1 AND s[1] > p[3] THEN p[3] ELSE s[1] END, s[2], 0]]
    WHERE q[0] <= q[1] AND (q[3] = 1 OR p[2] <> 0) |
    CASE WHEN q[3] = 0 THEN [q[0], q[1], q[2]]
         WHEN p[0] = 1 THEN [p[1] - q[1], p[1] - q[0], q[2]]
         ELSE [q[0] + p[1], q[1] + p[1], q[2]] END])] |
    // the sweep: +k where a piece starts, -k past its end; state [count, position, segments]
    reduce(st = [0, null, []], e IN coll.sort(reduce(ev = [], q IN pieces | ev + [[q[0], q[2]], [q[1] + 1, -q[2]]])) |
      [st[0] + e[1], e[0],
       CASE WHEN st[0] > 0 AND e[0] > st[1] THEN
         CASE WHEN size(st[2]) > 0 AND st[2][-1][1] = st[1] - 1 AND st[2][-1][2] = st[0]
              THEN st[2][..-1] + [[st[2][-1][0], e[0] - 1, st[0]]]
              ELSE st[2] + [[st[1], e[0] - 1, st[0]]] END
       ELSE st[2] END])[2]))
RETURN reduce(n = 0, s IN cnt | n + CASE WHEN s[0] <= 2026 AND 2026 <= s[1] THEN s[2] ELSE 0 END) AS part2;
