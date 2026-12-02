// Advent of Code 2019 - Day 14: Space Stoichiometry
// https://adventofcode.com/2019/day/14
// Chemicals are indexed; each reaction is [output quantity, dense list of input quantities per chemical]. The
// chemicals are put in topological order (longest distance from FUEL, relaxed n times), so when a chemical is
// processed all its consumers already added their need: runs = ceil(need / output). ore(f) is one reduce over that
// order. Part 1 = ore(1). Part 2: largest f with ore(f) <= 10^12, by doubling then bisection in one reduce
// (state [lo, hi, ore(1)], hi = -1 while no upper bound is known).

CYPHER 25
LET rs = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [side IN split(trim(l), ' => ') | [t IN split(side, ', ') | [toInteger(split(t, ' ')[0]), split(t, ' ')[1]]]]]
LET names = coll.distinct(coll.flatten([r IN rs | [t IN r[0] + r[1] | t[1]]]))
LET n = size(names)
LET ore = coll.indexOf(names, 'ORE')
LET fuel = coll.indexOf(names, 'FUEL')
// prod[c] = [output quantity, [quantity of chemical i used per run]] (null for ORE)
LET prod = [c IN range(0, n - 1) | head([r IN rs WHERE r[1][0][1] = names[c] |
  [r[1][0][0], [i IN range(0, n - 1) | reduce(q = 0, t IN r[0] | q + CASE WHEN t[1] = names[i] THEN t[0] ELSE 0 END)]]])]
LET cons = [c IN range(0, n - 1) | [o IN range(0, n - 1) WHERE prod[o] IS NOT NULL AND prod[o][1][c] > 0]]
LET lev = reduce(lv = [c IN range(0, n - 1) | 0], _ IN range(1, n) |
  [c IN range(0, n - 1) | reduce(m = 0, o IN cons[c] | CASE WHEN lv[o] + 1 > m THEN lv[o] + 1 ELSE m END)])
LET order = coll.flatten([L IN range(0, n) | [c IN range(0, n - 1) WHERE lev[c] = L AND c <> ore]])
LET T = 1000000000000
LET s = reduce(st = [0, -1, 0], _ IN range(1, 200) |
  CASE WHEN st[1] >= 0 AND st[1] - st[0] <= 1 THEN st ELSE
  head([x IN [CASE WHEN st[1] < 0 THEN CASE WHEN st[0] = 0 THEN 1 ELSE 2 * st[0] END ELSE (st[0] + st[1]) / 2 END] |
  head([o IN [reduce(need = [c IN range(0, n - 1) | CASE c WHEN fuel THEN x ELSE 0 END], c IN order |
      head([runs IN [(need[c] + prod[c][0] - 1) / prod[c][0]] |
        [i IN range(0, n - 1) | need[i] + runs * prod[c][1][i]]]))[ore]] |
    [CASE WHEN o <= T THEN x ELSE st[0] END, CASE WHEN o <= T THEN st[1] ELSE x END,
     CASE x WHEN 1 THEN o ELSE st[2] END]])]) END)
RETURN s[2] AS part1, CASE WHEN s[1] >= 0 AND s[1] - s[0] = 1 THEN s[0] END AS part2;
