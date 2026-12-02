// Advent of Code 2017 - Day 23: Coprocessor Conflagration
// https://adventofcode.com/2017/day/23
// CS: Interpreter (registers a..h in a list) | Graph: none
// Instructions are parsed once into [op, x register | -1, x value, y register | -1, y value].
// Op codes: 0 set, 1 sub, 2 mul, 3 jnz. Steps run as an outer x inner reduce that skips once halted.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), ' ')]
LET n = size(lines)
LET names = split('abcdefgh', '')
LET prog = [w IN lines |
  [coll.indexOf(['set', 'sub', 'mul', 'jnz'], w[0]),
   coalesce(coll.indexOf(names, w[1]), -1), CASE WHEN w[1] IN names THEN 0 ELSE toInteger(w[1]) END,
   coalesce(coll.indexOf(names, w[2]), -1), CASE WHEN w[2] IN names THEN 0 ELSE toInteger(w[2]) END]]
// Part 1: a = 0, count the mul instructions executed.
LET run1 = reduce(s0 = {ip: 0, r: [x IN names | 0], muls: 0}, _o IN range(1, 1000) |
  CASE WHEN s0.ip < 0 OR s0.ip >= n THEN s0 ELSE
  reduce(s = s0, _ IN range(1, 1000) |
    CASE WHEN s.ip < 0 OR s.ip >= n THEN s ELSE
    head([g IN [prog[s.ip]] |
      head([v IN [[CASE WHEN g[1] >= 0 THEN s.r[g[1]] ELSE g[2] END,
                   CASE WHEN g[3] >= 0 THEN s.r[g[3]] ELSE g[4] END]] |
      CASE g[0]
        WHEN 3 THEN {ip: s.ip + CASE WHEN v[0] <> 0 THEN v[1] ELSE 1 END, r: s.r, muls: s.muls}
        ELSE {ip: s.ip + 1, muls: s.muls + CASE g[0] WHEN 2 THEN 1 ELSE 0 END,
              r: [k IN range(0, 7) | CASE k WHEN g[1] THEN
                   CASE g[0] WHEN 0 THEN v[1] WHEN 1 THEN v[0] - v[1] ELSE v[0] * v[1] END
                 ELSE s.r[k] END]}
      END])]) END) END)
LET part1 = CASE WHEN run1.ip < 0 OR run1.ip >= n THEN run1.muls END
// Part 2: with a = 1 the program counts the composite numbers b, b + step, ..., c (h += 1 when some d * e = b,
// d and e in 2..b); step is the last `sub b -k`. Run the set-up code (until the first `set f`) for b and c, then
// count composites by trial division up to sqrt(b).
LET f0 = head([i IN range(0, n - 1) WHERE lines[i][0] = 'set' AND lines[i][1] = 'f'])
LET step = -toInteger(last([w IN lines WHERE w[0] = 'sub' AND w[1] = 'b' AND NOT w[2] IN names | w[2]]))
LET setup = reduce(s = {ip: 0, r: [x IN names | CASE x WHEN 'a' THEN 1 ELSE 0 END]}, _ IN range(1, 100) |
  CASE WHEN s.ip = f0 OR s.ip < 0 OR s.ip >= n THEN s ELSE
  head([g IN [prog[s.ip]] |
    head([v IN [[CASE WHEN g[1] >= 0 THEN s.r[g[1]] ELSE g[2] END,
                 CASE WHEN g[3] >= 0 THEN s.r[g[3]] ELSE g[4] END]] |
    CASE g[0]
      WHEN 3 THEN {ip: s.ip + CASE WHEN v[0] <> 0 THEN v[1] ELSE 1 END, r: s.r}
      ELSE {ip: s.ip + 1,
            r: [k IN range(0, 7) | CASE k WHEN g[1] THEN
                 CASE g[0] WHEN 0 THEN v[1] WHEN 1 THEN v[0] - v[1] ELSE v[0] * v[1] END
               ELSE s.r[k] END]}
    END])]) END)
LET b = setup.r[1]
LET c = setup.r[2]
LET part2 = CASE WHEN setup.ip = f0 AND step > 0 THEN
  size([x IN range(b, c, step) WHERE any(d IN range(2, toInteger(sqrt(x))) WHERE x % d = 0)]) END
RETURN part1, part2;
