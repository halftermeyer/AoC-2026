// Advent of Code 2016 - Day 23: Safe Cracking
// https://adventofcode.com/2016/day/23
// Assembunny (day 12) plus tgl. State = {ip, r: [a, b, c, d], ops: op codes} (tgl only changes op codes; the
// arguments are parsed once into [x register | -1, x value, y register | -1, y value]).
// Op codes: 0 cpy, 1 inc, 2 dec, 3 jnz, 4 tgl. Two peepholes on the current op codes:
//   inc X / dec Y / jnz Y -2 (either order of the first two)          -> X += Y, Y = 0
//   cpy S Y / inc X / dec Y / jnz Y -2 / dec Z / jnz Z -5               -> X += S * Z, Y = 0, Z = 0
// Steps run as an outer x inner reduce that skips once the program has halted (as on day 12).
// @params {a1: 7, a2: 12}
// @example-params {a1: 0, a2: 0}

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l <> '' | split(l, ' ')]
LET n = size(lines)
LET regs = ['a', 'b', 'c', 'd']
LET ops0 = [w IN lines | coll.indexOf(['cpy', 'inc', 'dec', 'jnz', 'tgl'], w[0])] + [9, 9, 9, 9, 9, 9]
LET args = [w IN lines |
  [coll.indexOf(regs, w[1]), CASE WHEN w[1] IN regs THEN 0 ELSE toInteger(w[1]) END,
   coalesce(coll.indexOf(regs, w[2]), -1), CASE WHEN w[2] IS NULL OR w[2] IN regs THEN 0 ELSE toInteger(w[2]) END]]
  + [[-1, 0, -1, 0], [-1, 0, -1, 0], [-1, 0, -1, 0], [-1, 0, -1, 0], [-1, 0, -1, 0], [-1, 0, -1, 0]]
LET runs = [a0 IN [$a1, $a2] | reduce(s0 = {ip: 0, r: [a0, 0, 0, 0], ops: ops0}, _o IN range(1, 1000) |
  CASE WHEN s0.ip < 0 OR s0.ip >= n THEN s0 ELSE
  reduce(s = s0, _ IN range(1, 1000) |
    CASE WHEN s.ip < 0 OR s.ip >= n THEN s ELSE
    head([o IN [s.ops[s.ip]] | head([g IN [args[s.ip]] |
      head([xv IN [CASE WHEN g[0] >= 0 THEN s.r[g[0]] ELSE g[1] END] |
      CASE
        // multiplication loop
        WHEN o = 0 AND s.ops[s.ip + 1] = 1 AND s.ops[s.ip + 2] = 2 AND s.ops[s.ip + 3] = 3
             AND s.ops[s.ip + 4] = 2 AND s.ops[s.ip + 5] = 3
             AND g[2] >= 0 AND args[s.ip + 2][0] = g[2] AND args[s.ip + 3][0] = g[2] AND args[s.ip + 3][2] = -1
             AND args[s.ip + 3][3] = -2 AND args[s.ip + 4][0] = args[s.ip + 5][0] AND args[s.ip + 5][2] = -1
             AND args[s.ip + 5][3] = -5 AND args[s.ip + 1][0] <> g[2] AND args[s.ip + 1][0] <> args[s.ip + 4][0]
             AND g[2] <> args[s.ip + 4][0] AND g[0] <> args[s.ip + 4][0] AND g[0] <> args[s.ip + 1][0]
             AND s.r[args[s.ip + 4][0]] > 0 AND xv > 0 THEN
          head([xyz IN [[args[s.ip + 1][0], g[2], args[s.ip + 4][0]]] |
            {ip: s.ip + 6, ops: s.ops,
             r: [k IN range(0, 3) | CASE k WHEN xyz[0] THEN s.r[k] + xv * s.r[xyz[2]] WHEN xyz[1] THEN 0
                                           WHEN xyz[2] THEN 0 ELSE s.r[k] END]}])
        // addition loop
        WHEN ((o = 1 AND s.ops[s.ip + 1] = 2) OR (o = 2 AND s.ops[s.ip + 1] = 1)) AND s.ops[s.ip + 2] = 3
             AND args[s.ip + 2][2] = -1 AND args[s.ip + 2][3] = -2 AND g[0] >= 0 AND args[s.ip + 1][0] >= 0
             AND g[0] <> args[s.ip + 1][0]
             AND args[s.ip + 2][0] = CASE o WHEN 2 THEN g[0] ELSE args[s.ip + 1][0] END
             AND s.r[args[s.ip + 2][0]] > 0 THEN
          head([xy IN [CASE o WHEN 1 THEN [g[0], args[s.ip + 1][0]] ELSE [args[s.ip + 1][0], g[0]] END] |
            {ip: s.ip + 3, ops: s.ops,
             r: [k IN range(0, 3) | CASE k WHEN xy[0] THEN s.r[k] + s.r[xy[1]] WHEN xy[1] THEN 0 ELSE s.r[k] END]}])
        WHEN o = 0 AND g[2] >= 0 THEN
          {ip: s.ip + 1, ops: s.ops, r: [k IN range(0, 3) | CASE k WHEN g[2] THEN xv ELSE s.r[k] END]}
        WHEN o = 1 AND g[0] >= 0 THEN
          {ip: s.ip + 1, ops: s.ops, r: [k IN range(0, 3) | CASE k WHEN g[0] THEN s.r[k] + 1 ELSE s.r[k] END]}
        WHEN o = 2 AND g[0] >= 0 THEN
          {ip: s.ip + 1, ops: s.ops, r: [k IN range(0, 3) | CASE k WHEN g[0] THEN s.r[k] - 1 ELSE s.r[k] END]}
        WHEN o = 3 AND xv <> 0 THEN
          {ip: s.ip + CASE WHEN g[2] >= 0 THEN s.r[g[2]] ELSE g[3] END, ops: s.ops, r: s.r}
        WHEN o = 4 THEN
          head([t IN [s.ip + xv] |
            {ip: s.ip + 1, r: s.r,
             ops: CASE WHEN 0 <= t < n THEN
               [k IN range(0, size(s.ops) - 1) | CASE WHEN k = t THEN
                  CASE s.ops[k] WHEN 0 THEN 3 WHEN 1 THEN 2 WHEN 2 THEN 1 WHEN 3 THEN 0 WHEN 4 THEN 1 END
                ELSE s.ops[k] END]
               ELSE s.ops END}])
        ELSE {ip: s.ip + 1, ops: s.ops, r: s.r}
      END])])]) END
  ) END).r[0]]
RETURN runs[0] AS part1, runs[1] AS part2;
