// Advent of Code 2023 - Day 14: Parabolic Reflector Dish
// https://adventofcode.com/2023/day/14
// The platform is a list of row strings. A tilt works on strings: transpose so the rocks roll along the strings,
// split each one on '#' and rewrite every segment as its O's then its dots (or dots then O's to roll to the end).
// Part 2: one :Seen node per platform state after each spin cycle (key = the rows joined, indexed); a fixed-point
// loop spins until a state comes back, then the load at cycle 1e9 is read from the node at the same cycle phase.

CYPHER 25
LET g = split($data, '\n')
LET os = string.join([i IN range(1, size(g)) | 'O'], ''), dots = string.join([i IN range(1, size(g)) | '.'], '')
// north tilt = transpose, roll to the start of each column string
LET cols = [j IN range(0, size(g[0]) - 1) | string.join([r IN g | substring(r, j, 1)], '')]
LET tilted = [c IN cols | string.join([s IN split(c, '#') |
               substring(os, 0, size(s) - size(replace(s, 'O', ''))) + substring(dots, 0, size(replace(s, 'O', '')))], '#')]
RETURN sum(reduce(l = 0, c IN tilted | l + reduce(x = 0, i IN range(0, size(c) - 1) |
         x + CASE WHEN substring(c, i, 1) = 'O' THEN size(c) - i ELSE 0 END))) AS part1;

CREATE INDEX seen_key IF NOT EXISTS FOR (s:Seen) ON (s.key);

CREATE INDEX seen_i IF NOT EXISTS FOR (s:Seen) ON (s.i);

CYPHER 25
LET g = split($data, '\n')
CREATE (:Cur {g: g, i: 0,
              os: string.join([i IN range(1, size(g)) | 'O'], ''), dots: string.join([i IN range(1, size(g)) | '.'], '')}),
       (:Seen {key: string.join(g, '/'), i: 0});

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (c:Cur) WHERE c.end IS NULL
  LET g = c.g, os = c.os, dots = c.dots, ni = c.i + 1
  // north: columns rolled to their start
  LET n = [c IN [j IN range(0, size(g[0]) - 1) | string.join([r IN g | substring(r, j, 1)], '')] |
           string.join([s IN split(c, '#') |
             substring(os, 0, size(s) - size(replace(s, 'O', ''))) + substring(dots, 0, size(replace(s, 'O', '')))], '#')]
  // west: rows rolled to their start
  LET w = [r IN [j IN range(0, size(n[0]) - 1) | string.join([c IN n | substring(c, j, 1)], '')] |
           string.join([s IN split(r, '#') |
             substring(os, 0, size(s) - size(replace(s, 'O', ''))) + substring(dots, 0, size(replace(s, 'O', '')))], '#')]
  // south: columns rolled to their end
  LET s = [c IN [j IN range(0, size(w[0]) - 1) | string.join([r IN w | substring(r, j, 1)], '')] |
           string.join([s IN split(c, '#') |
             substring(dots, 0, size(replace(s, 'O', ''))) + substring(os, 0, size(s) - size(replace(s, 'O', '')))], '#')]
  // east: rows rolled to their end
  LET e = [r IN [j IN range(0, size(s[0]) - 1) | string.join([c IN s | substring(c, j, 1)], '')] |
           string.join([s IN split(r, '#') |
             substring(dots, 0, size(replace(s, 'O', ''))) + substring(os, 0, size(s) - size(replace(s, 'O', '')))], '#')]
  LET key = string.join(e, '/')
  LET load = reduce(l = 0, i IN range(0, size(e) - 1) | l + (size(e) - i) * (size(e[i]) - size(replace(e[i], 'O', ''))))
  OPTIONAL MATCH (p:Seen {key: key})
  SET c.g = e, c.i = ni, c.end = CASE WHEN p IS NULL THEN null ELSE ni END, c.start = p.i
  FOREACH (_ IN CASE WHEN p IS NULL THEN [1] ELSE [] END | CREATE (:Seen {key: key, i: ni, load: load}))
  WITH count(*) AS k
  RETURN CASE k WHEN 0 THEN 1/0 ELSE k END AS k
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS st
FILTER st.committed = true
RETURN count(*) AS spin_cycles;

MATCH (c:Cur)
MATCH (s:Seen {i: c.start + (1_000_000_000 - c.start) % (c.end - c.start)})
RETURN s.load AS part2;
