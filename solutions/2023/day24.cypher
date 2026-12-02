// Advent of Code 2023 - Day 24: Never Tell Me The Odds
// https://adventofcode.com/2023/day/24
// Example: test area 7..27 and velocity search radius 5 instead of 2e14..4e14 and 1000.
// @example-params {lo: 7, hi: 27, r: 5}
// @params {lo: 200000000000000, hi: 400000000000000, r: 1000}
// No graph. Part 1: Cramer's rule for each pair of paths in XY; "in the future" is tested exactly on integer signs,
// the crossing point in floats (only the test-area bounds need it).
// Part 2, exact integers only (a 6x6 elimination overflows 64 bits, floats lose the last digits): two hailstones
// with the same velocity u on an axis are a fixed distance apart on it, so the rock's velocity V on that axis must
// satisfy (V - u) | distance. Each axis keeps the V in [-r, r] passing every such pair (usually one value). For
// each candidate (Vx, Vy, Vz) the rock position P is where hailstones 0 and 1 meet in the rock's frame (their
// velocities minus V), solved exactly in XY; the candidate is kept if P hits every hailstone at an integer time.

CYPHER 25
LET hs = [l IN split($data, '\n') | [v IN split(replace(replace(l, ' ', ''), '@', ','), ',') | toInteger(v)]]
LET n = size(hs)
LET part1 = size([ij IN coll.flatten([i IN range(0, n - 2) | [j IN range(i + 1, n - 1) | [i, j]]]) WHERE
  reduce(ok = false, q IN [[hs[ij[0]], hs[ij[1]], hs[ij[0]][3] * hs[ij[1]][4] - hs[ij[0]][4] * hs[ij[1]][3]]] |
    CASE WHEN q[2] = 0 THEN false ELSE
    reduce(ok2 = false, nm IN [[(q[1][0] - q[0][0]) * q[1][4] - (q[1][1] - q[0][1]) * q[1][3],
                                (q[1][0] - q[0][0]) * q[0][4] - (q[1][1] - q[0][1]) * q[0][3]]] |
      // t1 = nm[0] / det, t2 = nm[1] / det: both must be >= 0
      CASE WHEN (nm[0] < 0) <> (q[2] < 0) OR (nm[1] < 0) <> (q[2] < 0) THEN false ELSE
        reduce(ok3 = false, t IN [toFloat(nm[0]) / q[2]] |
          $lo <= q[0][0] + q[0][3] * t <= $hi AND $lo <= q[0][1] + q[0][4] * t <= $hi) END) END)])
// per-axis velocity candidates
LET cand = [ax IN range(0, 2) |
  reduce(vs = range(-$r, $r), pr IN [ij IN coll.flatten([i IN range(0, n - 2) | [j IN range(i + 1, n - 1) | [i, j]]])
                                     WHERE hs[ij[0]][3 + ax] = hs[ij[1]][3 + ax]] |
    [v IN vs WHERE CASE WHEN v = hs[pr[0]][3 + ax] THEN hs[pr[0]][ax] = hs[pr[1]][ax]
                        ELSE (hs[pr[1]][ax] - hs[pr[0]][ax]) % (v - hs[pr[0]][3 + ax]) = 0 END])]
LET sols = [s IN coll.flatten([vx IN cand[0] | coll.flatten([vy IN cand[1] | [vz IN cand[2] |
  reduce(res = null, a IN [[hs[0][3] - vx, hs[0][4] - vy, hs[0][5] - vz]] |
  reduce(res2 = null, b IN [[hs[1][3] - vx, hs[1][4] - vy, hs[1][5] - vz]] |
  reduce(res3 = null, den IN [a[0] * b[1] - a[1] * b[0]] |
    CASE WHEN den = 0 THEN null ELSE
    reduce(res4 = null, num IN [(hs[1][0] - hs[0][0]) * b[1] - (hs[1][1] - hs[0][1]) * b[0]] |
      CASE WHEN num % den <> 0 THEN null ELSE
      reduce(res5 = null, p IN [[hs[0][0] + a[0] * (num / den), hs[0][1] + a[1] * (num / den), hs[0][2] + a[2] * (num / den)]] |
        CASE WHEN all(h IN hs WHERE
               reduce(ok = false, c IN [[h[3] - vx, h[4] - vy, h[5] - vz]] |
                 reduce(ok2 = false, k IN [[x IN range(0, 2) WHERE c[x] <> 0][0]] |
                   CASE WHEN k IS NULL THEN p[0] = h[0] AND p[1] = h[1] AND p[2] = h[2]
                        WHEN (p[k] - h[k]) % c[k] <> 0 THEN false
                        ELSE all(x IN range(0, 2) WHERE p[x] - h[x] = c[x] * ((p[k] - h[k]) / c[k])) END)))
             THEN p ELSE null END) END) END)))]])]) WHERE s IS NOT NULL]
RETURN part1, sols[0][0] + sols[0][1] + sols[0][2] AS part2, size(sols) AS solutions;
