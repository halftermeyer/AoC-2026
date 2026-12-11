// Advent of Code 2026 - Day 11: Sprawling Warehouse (variant: local functions, Relate preview)
// https://adventofcode.com/2026/day/11
// $data = puzzle input. Statements end with ';' at end of line.
// Example: item 2026 (part 1 = 3545); 40 location IDs give item 2026 (part 2 = 40).
// @preview local-callables
// The machine as two local functions: parse(line) turns a line into [sub, x, cond, y], run(acc, ins) executes one
// parsed instruction. A reduce then folds the program over the item number. Part 2 adds pieces(seg, ins) and
// sweep(pieces), the two halves of one instruction on the step function of day11.cypher.

// part 1
CYPHER 25
DEFINE FUNCTION parse(line) {
  LET t = split(line, ' ')
  RETURN [CASE t[2] WHEN 'acc' THEN 0 ELSE 1 END,
          toInteger(CASE t[2] WHEN 'acc' THEN t[4] ELSE t[2] END),
          CASE WHEN size(t) < 6 THEN 0 WHEN t[size(t) - 2] = '<' THEN -1 ELSE 1 END,
          CASE WHEN size(t) < 6 THEN 0 ELSE toInteger(t[size(t) - 1]) END] AS ins LIMIT 1
}
DEFINE FUNCTION run(a, p) {
  RETURN CASE WHEN p[2] = -1 AND a >= p[3] OR p[2] = 1 AND a <= p[3] THEN a
              WHEN p[0] = 0 THEN a + p[1]
              ELSE p[1] - a END AS acc LIMIT 1
}
LET prog = [l IN split($data, '\n') WHERE l <> '' | parse(l)]
RETURN reduce(a = 2026, p IN prog | run(a, p)) AS part1;

// part 2: as in day11.cypher, cnt(v) = how many starting IDs put the accumulator on v, a step function of disjoint
// [lo, hi, k] segments. pieces() splits one segment at the instruction's threshold and moves the part where it runs;
// sweep() adds overlapping pieces back into disjoint segments, merging neighbours with equal counts.
CYPHER 25
DEFINE FUNCTION parse(line) {
  LET t = split(line, ' ')
  RETURN [CASE t[2] WHEN 'acc' THEN 0 ELSE 1 END,
          toInteger(CASE t[2] WHEN 'acc' THEN t[4] ELSE t[2] END),
          CASE WHEN size(t) < 6 THEN 0 WHEN t[size(t) - 2] = '<' THEN -1 ELSE 1 END,
          CASE WHEN size(t) < 6 THEN 0 ELSE toInteger(t[size(t) - 1]) END] AS ins LIMIT 1
}
DEFINE FUNCTION pieces(s, p) {
  RETURN [q IN [
      [CASE WHEN p[2] = 1 AND s[0] <= p[3] THEN p[3] + 1 ELSE s[0] END,
       CASE WHEN p[2] = -1 AND s[1] >= p[3] THEN p[3] - 1 ELSE s[1] END, s[2], 1],
      [CASE WHEN p[2] = -1 AND s[0] < p[3] THEN p[3] ELSE s[0] END,
       CASE WHEN p[2] = 1 AND s[1] > p[3] THEN p[3] ELSE s[1] END, s[2], 0]]
    WHERE q[0] <= q[1] AND (q[3] = 1 OR p[2] <> 0) |
    CASE WHEN q[3] = 0 THEN [q[0], q[1], q[2]]
         WHEN p[0] = 1 THEN [p[1] - q[1], p[1] - q[0], q[2]]
         ELSE [q[0] + p[1], q[1] + p[1], q[2]] END] AS ps LIMIT 1
}
DEFINE FUNCTION sweep(ps) {
  LET events = coll.sort(reduce(ev = [], q IN ps | ev + [[q[0], q[2]], [q[1] + 1, -q[2]]]))
  RETURN reduce(st = [0, null, []], e IN events |
      [st[0] + e[1], e[0],
       CASE WHEN st[0] > 0 AND e[0] > st[1] THEN
         CASE WHEN size(st[2]) > 0 AND st[2][-1][1] = st[1] - 1 AND st[2][-1][2] = st[0]
              THEN st[2][..-1] + [[st[2][-1][0], e[0] - 1, st[0]]]
              ELSE st[2] + [[st[1], e[0] - 1, st[0]]] END
       ELSE st[2] END])[2] AS segs LIMIT 1
}
LET prog = [l IN split($data, '\n') WHERE l <> '' | parse(l)]
LET cnt = reduce(f = [[-100000000000000000, 100000000000000000, 1]], p IN prog |
  sweep(reduce(acc = [], s IN f | acc + pieces(s, p))))
RETURN reduce(n = 0, s IN cnt | n + CASE WHEN s[0] <= 2026 AND 2026 <= s[1] THEN s[2] ELSE 0 END) AS part2;
