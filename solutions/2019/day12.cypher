// Advent of Code 2019 - Day 12: The N-Body Problem
// https://adventofcode.com/2019/day/12
// @example-params {steps: 10}
// @example2-params {steps: 100}
// @params {steps: 1000}
// The three axes are independent: each axis is a state [p0, p1, p2, p3, v0, v1, v2, v3] stepped by a reduce.
// Part 1 steps every axis $steps times and combines them into the energy. Part 2: the motion is reversible, so
// each axis comes back to its initial state; its period is found by an outer x inner reduce (at most 1000 x 1000
// steps, a done state is carried through), and the answer is the LCM of the three periods.

CYPHER 25
LET moons = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [kv IN split(replace(replace(trim(l), '<', ''), '>', ''), ', ') | toInteger(split(kv, '=')[1])]]
LET init = [ax IN range(0, 2) | [m IN moons | m[ax]] + [m IN moons | 0]]
LET n = size(moons)
// one step of an axis state
LET after = [s0 IN init | reduce(s = s0, _ IN range(1, $steps) |
  head([v IN [[i IN range(0, n - 1) | s[n + i] + reduce(a = 0, j IN range(0, n - 1) | a + sign(s[j] - s[i]))]] |
    [i IN range(0, n - 1) | s[i] + v[i]] + v]))]
LET part1 = reduce(e = 0, i IN range(0, n - 1) |
  e + reduce(p = 0, ax IN range(0, 2) | p + abs(after[ax][i])) * reduce(k = 0, ax IN range(0, 2) | k + abs(after[ax][n + i])))
LET periods = [s0 IN init |
  reduce(t0 = s0 + [0, 0], _x IN range(1, 1000) | CASE WHEN t0[2 * n + 1] > 0 THEN t0 ELSE
  reduce(t = t0, _y IN range(1, 1000) | CASE WHEN t[2 * n + 1] > 0 THEN t ELSE
    head([v IN [[i IN range(0, n - 1) | t[n + i] + reduce(a = 0, j IN range(0, n - 1) | a + sign(t[j] - t[i]))]] |
      head([s IN [[i IN range(0, n - 1) | t[i] + v[i]] + v] |
        s + [t[2 * n] + 1, CASE WHEN s = s0 THEN t[2 * n] + 1 ELSE 0 END]])]) END) END)[2 * n + 1]]
LET gcd = reduce(g = [periods[0], periods[1]], _ IN range(1, 200) | CASE WHEN g[1] = 0 THEN g ELSE [g[1], g[0] % g[1]] END)[0]
LET l2 = periods[0] / gcd * periods[1]
LET gcd2 = reduce(g = [l2, periods[2]], _ IN range(1, 200) | CASE WHEN g[1] = 0 THEN g ELSE [g[1], g[0] % g[1]] END)[0]
LET part2 = CASE WHEN periods[0] > 0 AND periods[1] > 0 AND periods[2] > 0 THEN l2 / gcd2 * periods[2] END
RETURN part1, part2;
