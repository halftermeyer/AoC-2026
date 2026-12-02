// Advent of Code 2017 - Day 22: Sporifica Virus
// https://adventofcode.com/2017/day/22
// @example-params {bursts1: 70, bursts2: 100}
// @params {bursts1: 10000, bursts2: 10000000}
// CS: Langton's-ant-like walk, grid packed in integers with a sliding window | Graph: none
// Node states 0 clean, 1 weakened, 2 infected, 3 flagged, two bits per cell, 30 cells per integer: the 600 x 600
// grid (map in the centre) is a list of 600 rows of 20 integers. A burst only touches a 32 x 60 window (64
// integers, 2 per row, chosen so the carrier is near its middle), so the inner reduce copies 64 integers per
// burst; when the carrier leaves the window, the outer step writes it back (rebuilding only those 32 rows) and
// cuts a new one. Part 1 uses only clean <-> infected. part = null if the carrier leaves the grid.

CYPHER 25
LET m = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET k = size(m)
LET H = 600
LET CW = 20
LET off = H / 2 - k / 2
LET P = [j IN range(0, 29) | toInteger(4 ^ j)]
LET dr = [-1, 0, 1, 0]
LET dc = [0, 1, 0, -1]
LET g0 = [i IN range(0, H - 1) | [j IN range(0, CW - 1) |
  CASE WHEN off <= i < off + k AND j * 30 < off + k AND j * 30 + 29 >= off THEN
    reduce(v = 0, x IN range(0, 29) | v + CASE WHEN off <= j * 30 + x < off + k
      AND substring(m[CASE WHEN off <= i < off + k THEN i - off ELSE 0 END],
                    CASE WHEN off <= j * 30 + x < off + k THEN j * 30 + x - off ELSE 0 END, 1) = '#'
      THEN 2 * P[x] ELSE 0 END)
  ELSE 0 END]]
// part rules, by current state: next state and turn (added to the direction 0 up, 1 right, 2 down, 3 left)
LET parts = [{n: $bursts1, nxt: [2, 2, 0, 0], turn: [3, 3, 1, 1]}, {n: $bursts2, nxt: [1, 2, 3, 0], turn: [3, 0, 1, 2]}]
LET res = [pt IN parts |
  reduce(a0 = {g: g0, r: H / 2, c: H / 2, d: 0, inf: 0, k: 0, fail: false}, _x IN range(1, 1000) |
  CASE WHEN a0.k >= pt.n OR a0.fail THEN a0 ELSE
  reduce(a = a0, _y IN range(1, 1000) |
    CASE WHEN a.k >= pt.n OR a.fail THEN a ELSE
    head([r0 IN [a.r - 16] | head([cc IN [a.c / 30 - CASE WHEN a.c % 30 < 15 THEN 1 ELSE 0 END] |
    CASE WHEN r0 < 0 OR r0 + 32 > H OR cc < 0 OR cc + 2 > CW THEN
      {g: a.g, r: a.r, c: a.c, d: a.d, inf: a.inf, k: a.k, fail: true} ELSE
    head([c0 IN [cc * 30] |
    // inner state t = [window, row, col, dir, infections, bursts]
    head([t IN [reduce(t1 = [coll.flatten([i IN range(r0, r0 + 31) | [a.g[i][cc], a.g[i][cc + 1]]], 1),
                             a.r, a.c, a.d, a.inf, a.k], _u IN range(1, 40) |
        CASE WHEN t1[5] >= pt.n OR t1[1] < r0 OR t1[1] >= r0 + 32 OR t1[2] < c0 OR t1[2] >= c0 + 60 THEN t1 ELSE
        reduce(t = t1, _v IN range(1, 40) |
          CASE WHEN t[5] >= pt.n OR t[1] < r0 OR t[1] >= r0 + 32 OR t[2] < c0 OR t[2] >= c0 + 60 THEN t ELSE
          head([x IN [[(t[1] - r0) * 2 + (t[2] - c0) / 30, P[(t[2] - c0) % 30]]] |
          head([s IN [(t[0][x[0]] / x[1]) % 4] | head([d IN [(t[3] + pt.turn[s]) % 4] |
            [t[0][0..x[0]] + [t[0][x[0]] + (pt.nxt[s] - s) * x[1]] + t[0][x[0] + 1..],
             t[1] + dr[d], t[2] + dc[d], d, t[4] + CASE pt.nxt[s] WHEN 2 THEN 1 ELSE 0 END, t[5] + 1]])])]) END) END)] |
      {g: [i IN range(0, H - 1) | CASE WHEN r0 <= i < r0 + 32 THEN
             [j IN range(0, CW - 1) | CASE j WHEN cc THEN t[0][(i - r0) * 2] WHEN cc + 1 THEN t[0][(i - r0) * 2 + 1]
                                     ELSE a.g[i][j] END]
           ELSE a.g[i] END],
       r: t[1], c: t[2], d: t[3], inf: t[4], k: t[5], fail: false}])]) END])]) END) END)]
LET part1 = CASE WHEN NOT res[0].fail AND res[0].k = parts[0].n THEN res[0].inf END
LET part2 = CASE WHEN NOT res[1].fail AND res[1].k = parts[1].n THEN res[1].inf END
RETURN part1, part2;
