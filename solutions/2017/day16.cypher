// Advent of Code 2017 - Day 16: Permutation Promenade
// https://adventofcode.com/2017/day/16
// @example-params {n: 5, times: 2}
// CS: Permutation simulation; part 2: the dance returns to the start after c dances, so 1e9 dances = 1e9 % c | Graph: none

CYPHER 25
LET n = coalesce($n, 16)
LET moves = [m IN split(trim($data), ',') |
  CASE left(m, 1)
    WHEN 's' THEN {t: 's', x: toInteger(substring(m, 1))}
    WHEN 'x' THEN head([p IN [split(substring(m, 1), '/')] | {t: 'x', a: toInteger(p[0]), b: toInteger(p[1])}])
    ELSE head([p IN [split(substring(m, 1), '/')] | {t: 'p', a: p[0], b: p[1]}])
  END]
LET start = split('abcdefghijklmnop', '')[0..n]
LET final = reduce(l = start, m IN moves |
  CASE m.t
    WHEN 's' THEN l[n - m.x..] + l[0..n - m.x]
    WHEN 'x' THEN [i IN range(0, n-1) | CASE i WHEN m.a THEN l[m.b] WHEN m.b THEN l[m.a] ELSE l[i] END]
    ELSE [c IN l | CASE c WHEN m.a THEN m.b WHEN m.b THEN m.a ELSE c END]
  END)
LET part1 = reduce(s = '', c IN final | s + c)
// part 2: dance again until the line is back to the start; seen[k] is the line after k dances
LET times = coalesce($times, 1000000000)
LET cyc = reduce(st = {seen: [start], cur: final, done: false}, _ IN range(1, 1000) |
  CASE WHEN st.done THEN st WHEN st.cur = start THEN {seen: st.seen, cur: st.cur, done: true} ELSE
    {seen: st.seen + [st.cur], done: false, cur: reduce(l = st.cur, m IN moves |
      CASE m.t
        WHEN 's' THEN l[n - m.x..] + l[0..n - m.x]
        WHEN 'x' THEN [i IN range(0, n-1) | CASE i WHEN m.a THEN l[m.b] WHEN m.b THEN l[m.a] ELSE l[i] END]
        ELSE [c IN l | CASE c WHEN m.a THEN m.b WHEN m.b THEN m.a ELSE c END]
      END)}
  END)
LET part2 = reduce(s = '', c IN cyc.seen[times % size(cyc.seen)] | s + c)
RETURN part1, part2;
