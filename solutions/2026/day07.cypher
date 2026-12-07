// Advent of Code 2026 - Day 7: Lava Flows
// https://adventofcode.com/2026/day/7
// $data = puzzle input. Statements end with ';' at end of line.
// Example: eight locations (part 1 = 10185,13797; it has no X, so part 2 = null).
// Variants: day07.graph.cypher (definitions as nodes, a fixed-point loop), day07.coll-zip.cypher (Relate preview).

// part 1: propagate what is known. A location becomes known as soon as one of its definitions has all its locations
// known: "at" at once, "from" one offset away, "between" the halfway point. Rounds repeat until SHOVEL is known (a
// location may have several definitions, which agree; many depend on locations that are never defined).
LET lines = [l IN split($data, '\n') WHERE l <> '']
LET words = [l IN lines | split(l, ' ')]
LET names = coll.sort(coll.distinct([w IN words | w[0]] + [w IN words WHERE w[3] = 'from' | w[4]]
                                     + reduce(acc = [], w IN words | acc + CASE w[2] WHEN 'between' THEN [w[3], w[5]] ELSE [] END)))
LET n = size(names)
// a definition: [kind, x, y, dependencies] with locations as indexes into names
LET defs = [w IN words |
  {at: coll.indexOf(names, w[0]),
   kind: CASE WHEN w[2] = 'at' THEN 'at' WHEN w[3] = 'from' THEN 'from' ELSE 'between' END,
   xy: CASE WHEN w[2] = 'at' THEN [toInteger(split(w[3], ',')[0]), toInteger(split(w[3], ',')[1])]
            WHEN w[3] = 'from' THEN [toInteger(split(w[2], ',')[0]), toInteger(split(w[2], ',')[1])] END,
   deps: CASE WHEN w[2] = 'at' THEN [] WHEN w[3] = 'from' THEN [coll.indexOf(names, w[4])]
              ELSE [coll.indexOf(names, w[3]), coll.indexOf(names, w[5])] END}]
LET byLocation = [i IN range(0, n - 1) | [d IN defs WHERE d.at = i]]
LET shovel = coll.indexOf(names, 'SHOVEL')
LET known = reduce(k = [i IN range(1, n) | null], round IN range(1, n) |
  CASE WHEN k[shovel] IS NOT NULL THEN k ELSE
    [i IN range(0, n - 1) | coalesce(k[i], head([d IN byLocation[i] WHERE all(j IN d.deps WHERE k[j] IS NOT NULL) |
      CASE d.kind
        WHEN 'at' THEN d.xy
        WHEN 'from' THEN [k[d.deps[0]][0] + d.xy[0], k[d.deps[0]][1] + d.xy[1]]
        ELSE [(k[d.deps[0]][0] + k[d.deps[1]][0]) / 2, (k[d.deps[0]][1] + k[d.deps[1]][1]) / 2]
      END]))]
  END)
RETURN toString(known[shovel][0]) + ',' + toString(known[shovel][1]) AS part1;

// part 2: X is not found by propagation: around it, most locations are only tied to other unknown locations (an offset
// between two of them, or one halfway between two others). Every line is a linear equation on the locations ("from":
// target - other = offset; "between": 2 target - a - b = 0), x and y sharing the coefficients: Gauss-Jordan
// elimination on sparse rows. Each row in turn absorbs the pivot rows of its locations, scales on its first remaining
// location (the new pivot), which then leaves every other pivot row. X is known when its pivot row has no other
// location. Rows stay short (12 terms at most) and the coefficients are halves at worst, so floats stay exact.
LET lines = [l IN split($data, '\n') WHERE l <> '']
LET words = [l IN lines | split(l, ' ')]
LET names = coll.sort(coll.distinct([w IN words | w[0]] + [w IN words WHERE w[3] = 'from' | w[4]]
                                     + reduce(acc = [], w IN words | acc + CASE w[2] WHEN 'between' THEN [w[3], w[5]] ELSE [] END)))
LET n = size(names)
// one equation per line, a row {t: [[location, coefficient], ...], x, y}: terms with the same location are added up
LET rows = [w IN words |
  reduce(r = null, raw IN [CASE WHEN w[2] = 'at' THEN [[w[0], 1.0]]
                                WHEN w[3] = 'from' THEN [[w[0], 1.0], [w[4], -1.0]]
                                ELSE [[w[0], 2.0], [w[3], -1.0], [w[5], -1.0]] END] |
    {t: [q IN [v IN coll.distinct([p IN raw | coll.indexOf(names, p[0])]) |
               [v, reduce(s = 0.0, p IN raw | s + CASE WHEN coll.indexOf(names, p[0]) = v THEN p[1] ELSE 0.0 END)]]
         WHERE q[1] <> 0.0],
     x: CASE WHEN w[2] = 'at' THEN toFloat(split(w[3], ',')[0]) WHEN w[3] = 'from' THEN toFloat(split(w[2], ',')[0]) ELSE 0.0 END,
     y: CASE WHEN w[2] = 'at' THEN toFloat(split(w[3], ',')[1]) WHEN w[3] = 'from' THEN toFloat(split(w[2], ',')[1]) ELSE 0.0 END})]
// Gauss-Jordan: pivots[v] is the row that gives location v, in terms of locations that are not pivots
LET pivots = reduce(pivots = [i IN range(1, n) | null], e IN rows |
  reduce(r = null, red IN [reduce(r = e, p IN e.t | CASE WHEN pivots[p[0]] IS NULL THEN r ELSE
           reduce(f = null, f0 IN [coalesce(head([q IN r.t WHERE q[0] = p[0] | q[1]]), 0.0)] |
             reduce(s = null, s0 IN [pivots[p[0]]] |
               {t: [q IN [v IN coll.distinct([q IN r.t | q[0]] + [q IN s0.t | q[0]]) |
                          [v, coalesce(head([q IN r.t WHERE q[0] = v | q[1]]), 0.0) - f0 * coalesce(head([q IN s0.t WHERE q[0] = v | q[1]]), 0.0)]]
                    WHERE q[1] <> 0.0],
                x: r.x - f0 * s0.x, y: r.y - f0 * s0.y}))
         END)] |
    CASE WHEN size(red.t) = 0 THEN pivots ELSE
      reduce(pr = null, piv IN [{v: red.t[0][0], t: [q IN red.t | [q[0], q[1] / red.t[0][1]]], x: red.x / red.t[0][1], y: red.y / red.t[0][1]}] |
        [j IN range(0, n - 1) |
          CASE WHEN j = piv.v THEN piv
               WHEN pivots[j] IS NULL THEN null
               ELSE reduce(g = null, g0 IN [coalesce(head([q IN pivots[j].t WHERE q[0] = piv.v | q[1]]), 0.0)] |
                 CASE WHEN g0 = 0.0 THEN pivots[j] ELSE
                   {v: j,
                    t: [q IN [v IN coll.distinct([q IN pivots[j].t | q[0]] + [q IN piv.t | q[0]]) |
                              [v, coalesce(head([q IN pivots[j].t WHERE q[0] = v | q[1]]), 0.0) - g0 * coalesce(head([q IN piv.t WHERE q[0] = v | q[1]]), 0.0)]]
                        WHERE q[1] <> 0.0],
                    x: pivots[j].x - g0 * piv.x, y: pivots[j].y - g0 * piv.y}
                 END)
          END])
    END))
LET x = coll.indexOf(names, 'X')
LET row = CASE WHEN x < 0 THEN null ELSE pivots[x] END
RETURN CASE WHEN row IS NULL OR size(row.t) <> 1 THEN null ELSE toString(toInteger(row.x)) + ',' + toString(toInteger(row.y)) END AS part2;
