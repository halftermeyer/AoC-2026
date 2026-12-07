// Advent of Code 2026 - Day 7, exploratory variant: points as pairs, combined with coll.zip.
// coll.zip(l1, l2) is a Relate preview (coll-zip): it pairs two lists element by element, so an offset is
// [p IN coll.zip(a, d) | p[0] + p[1]] and a halfway point [p IN coll.zip(a, b) | (p[0] + p[1]) / 2], in any dimension.
// @preview coll-zip

// part 1: the same propagation as day07.cypher, with the point arithmetic done on zipped pairs
LET lines = [l IN split($data, '\n') WHERE l <> '']
LET words = [l IN lines | split(l, ' ')]
LET names = coll.sort(coll.distinct([w IN words | w[0]] + [w IN words WHERE w[3] = 'from' | w[4]]
                                     + reduce(acc = [], w IN words | acc + CASE w[2] WHEN 'between' THEN [w[3], w[5]] ELSE [] END)))
LET n = size(names)
LET defs = [w IN words |
  {at: coll.indexOf(names, w[0]),
   kind: CASE WHEN w[2] = 'at' THEN 'at' WHEN w[3] = 'from' THEN 'from' ELSE 'between' END,
   xy: CASE WHEN w[2] = 'at' THEN [c IN split(w[3], ',') | toInteger(c)]
            WHEN w[3] = 'from' THEN [c IN split(w[2], ',') | toInteger(c)] END,
   deps: CASE WHEN w[2] = 'at' THEN [] WHEN w[3] = 'from' THEN [coll.indexOf(names, w[4])]
              ELSE [coll.indexOf(names, w[3]), coll.indexOf(names, w[5])] END}]
LET byLocation = [i IN range(0, n - 1) | [d IN defs WHERE d.at = i]]
LET shovel = coll.indexOf(names, 'SHOVEL')
LET known = reduce(k = [i IN range(1, n) | null], round IN range(1, n) |
  CASE WHEN k[shovel] IS NOT NULL THEN k ELSE
    [i IN range(0, n - 1) | coalesce(k[i], head([d IN byLocation[i] WHERE all(j IN d.deps WHERE k[j] IS NOT NULL) |
      CASE d.kind
        WHEN 'at' THEN d.xy
        WHEN 'from' THEN [p IN coll.zip(k[d.deps[0]], d.xy) | p[0] + p[1]]
        ELSE [p IN coll.zip(k[d.deps[0]], k[d.deps[1]]) | (p[0] + p[1]) / 2]
      END]))]
  END)
RETURN reduce(s = '', c IN known[shovel] | s + CASE s WHEN '' THEN '' ELSE ',' END + toString(c)) AS part1;

// part 2: the same Gauss-Jordan elimination as day07.cypher. A row keeps its locations and their coefficients as two
// parallel lists, v and c, zipped back together to look a coefficient up or to drop the zeros, and its right-hand
// side as a point xy, so "row - f * pivot row" is [p IN coll.zip(r.xy, s.xy) | p[0] - f * p[1]] in both coordinates.
LET lines = [l IN split($data, '\n') WHERE l <> '']
LET words = [l IN lines | split(l, ' ')]
LET names = coll.sort(coll.distinct([w IN words | w[0]] + [w IN words WHERE w[3] = 'from' | w[4]]
                                     + reduce(acc = [], w IN words | acc + CASE w[2] WHEN 'between' THEN [w[3], w[5]] ELSE [] END)))
LET n = size(names)
LET rows = [w IN words |
  reduce(r = null, raw IN [CASE WHEN w[2] = 'at' THEN [[w[0], 1.0]]
                                WHEN w[3] = 'from' THEN [[w[0], 1.0], [w[4], -1.0]]
                                ELSE [[w[0], 2.0], [w[3], -1.0], [w[5], -1.0]] END] |
    reduce(z = null, terms IN [[q IN [v IN coll.distinct([p IN raw | coll.indexOf(names, p[0])]) |
                                      [v, reduce(s = 0.0, p IN raw | s + CASE WHEN coll.indexOf(names, p[0]) = v THEN p[1] ELSE 0.0 END)]]
                                WHERE q[1] <> 0.0]] |
      {v: [q IN terms | q[0]], c: [q IN terms | q[1]],
       xy: CASE WHEN w[2] = 'at' THEN [p IN split(w[3], ',') | toFloat(p)]
                WHEN w[3] = 'from' THEN [p IN split(w[2], ',') | toFloat(p)] ELSE [0.0, 0.0] END}))]
LET pivots = reduce(pivots = [i IN range(1, n) | null], e IN rows |
  reduce(r = null, red IN [reduce(r = e, pv IN e.v | CASE WHEN pivots[pv] IS NULL THEN r ELSE
           reduce(z = null, f IN [coalesce(head([p IN coll.zip(r.v, r.c) WHERE p[0] = pv | p[1]]), 0.0)] |
             reduce(z2 = null, s IN [pivots[pv]] |
               reduce(z3 = null, terms IN [[q IN [v IN coll.distinct(r.v + s.v) |
                          [v, coalesce(head([p IN coll.zip(r.v, r.c) WHERE p[0] = v | p[1]]), 0.0)
                              - f * coalesce(head([p IN coll.zip(s.v, s.c) WHERE p[0] = v | p[1]]), 0.0)]] WHERE q[1] <> 0.0]] |
                 {v: [q IN terms | q[0]], c: [q IN terms | q[1]], xy: [p IN coll.zip(r.xy, s.xy) | p[0] - f * p[1]]})))
         END)] |
    CASE WHEN size(red.v) = 0 THEN pivots ELSE
      reduce(z = null, piv IN [{v: red.v, c: [k IN red.c | k / red.c[0]], xy: [k IN red.xy | k / red.c[0]]}] |
        [j IN range(0, n - 1) |
          CASE WHEN j = piv.v[0] THEN piv
               WHEN pivots[j] IS NULL THEN null
               ELSE reduce(z2 = null, g IN [coalesce(head([p IN coll.zip(pivots[j].v, pivots[j].c) WHERE p[0] = piv.v[0] | p[1]]), 0.0)] |
                 CASE WHEN g = 0.0 THEN pivots[j] ELSE
                   reduce(z3 = null, terms IN [[q IN [v IN coll.distinct(pivots[j].v + piv.v) |
                          [v, coalesce(head([p IN coll.zip(pivots[j].v, pivots[j].c) WHERE p[0] = v | p[1]]), 0.0)
                              - g * coalesce(head([p IN coll.zip(piv.v, piv.c) WHERE p[0] = v | p[1]]), 0.0)]] WHERE q[1] <> 0.0]] |
                     {v: [q IN terms | q[0]], c: [q IN terms | q[1]], xy: [p IN coll.zip(pivots[j].xy, piv.xy) | p[0] - g * p[1]]})
                 END)
          END])
    END))
LET x = coll.indexOf(names, 'X')
LET row = CASE WHEN x < 0 THEN null ELSE pivots[x] END
RETURN CASE WHEN row IS NULL OR size(row.v) <> 1 THEN null
            ELSE reduce(s = '', k IN row.xy | s + CASE s WHEN '' THEN '' ELSE ',' END + toString(toInteger(k))) END AS part2;
