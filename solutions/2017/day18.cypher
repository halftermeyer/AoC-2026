// Advent of Code 2017 - Day 18: Duet
// https://adventofcode.com/2017/day/18
// CS: Interpreter (registers in a list indexed by name position) | Graph: none
// Instructions are parsed once into [op, x register | -1, x value, y register | -1, y value].
// Op codes: 0 snd, 1 set, 2 add, 3 mul, 4 mod, 5 rcv, 6 jgz. Steps run as an outer x inner reduce that
// skips once the run is over.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), ' ')]
LET n = size(lines)
LET names = coll.distinct([w IN lines WHERE w[1] =~ '[a-z]' | w[1]] + [w IN lines WHERE w[2] =~ '[a-z]' | w[2]])
LET prog = [w IN lines |
  [coll.indexOf(['snd', 'set', 'add', 'mul', 'mod', 'rcv', 'jgz'], w[0]),
   coalesce(coll.indexOf(names, w[1]), -1), CASE WHEN w[1] IN names THEN 0 ELSE toInteger(w[1]) END,
   coalesce(coll.indexOf(names, w[2]), -1), CASE WHEN w[2] IS NULL OR w[2] IN names THEN 0 ELSE toInteger(w[2]) END]]
// Part 1: snd plays a sound, rcv recovers the last one when X <> 0.
LET run1 = reduce(s0 = {ip: 0, r: [x IN names | 0], snd: null, rec: null}, _o IN range(1, 1000) |
  CASE WHEN s0.rec IS NOT NULL OR s0.ip < 0 OR s0.ip >= n THEN s0 ELSE
  reduce(s = s0, _ IN range(1, 1000) |
    CASE WHEN s.rec IS NOT NULL OR s.ip < 0 OR s.ip >= n THEN s ELSE
    head([g IN [prog[s.ip]] |
      head([v IN [[CASE WHEN g[1] >= 0 THEN s.r[g[1]] ELSE g[2] END,
                   CASE WHEN g[3] >= 0 THEN s.r[g[3]] ELSE g[4] END]] |
      CASE g[0]
        WHEN 0 THEN {ip: s.ip + 1, r: s.r, snd: v[0], rec: null}
        WHEN 5 THEN {ip: s.ip + 1, r: s.r, snd: s.snd, rec: CASE WHEN v[0] <> 0 THEN s.snd END}
        WHEN 6 THEN {ip: s.ip + CASE WHEN v[0] > 0 THEN v[1] ELSE 1 END, r: s.r, snd: s.snd, rec: null}
        ELSE {ip: s.ip + 1, snd: s.snd, rec: null,
              r: [k IN range(0, size(s.r) - 1) | CASE k WHEN g[1] THEN
                   CASE g[0] WHEN 1 THEN v[1] WHEN 2 THEN v[0] + v[1] WHEN 3 THEN v[0] * v[1] ELSE v[0] % v[1] END
                 ELSE s.r[k] END]}
      END])]) END) END)
LET part1 = run1.rec
// Part 2: two copies (p = 0, 1) exchanging values through queues; one reduce element steps one program
// (alternating). A program is blocked on rcv with an empty queue or once it is off the program; when both are
// blocked the run is over. part2 = values sent by program 1 (null if the step budget ran out).
LET pi = coll.indexOf(names, 'p')
LET run2 = reduce(s0 = {ip: [0, 0], r: [[k IN range(0, size(names) - 1) | 0], [k IN range(0, size(names) - 1) | CASE k WHEN pi THEN 1 ELSE 0 END]],
                        q: [[], []], sent: 0, done: false}, _o IN range(1, 2000) |
  CASE WHEN s0.done THEN s0 ELSE
  reduce(s = s0, k IN range(0, 999) |
    CASE WHEN s.done THEN s ELSE
    head([p IN [k % 2] | head([o IN [1 - k % 2] |
    head([bl IN [[x IN [0, 1] | s.ip[x] < 0 OR s.ip[x] >= n OR (coalesce(prog[s.ip[x]][0], 5) = 5 AND size(s.q[x]) = 0)]] |
    CASE WHEN bl[p] THEN CASE WHEN bl[o] THEN {ip: s.ip, r: s.r, q: s.q, sent: s.sent, done: true} ELSE s END ELSE
    head([g IN [prog[s.ip[p]]] | head([rg IN [s.r[p]] |
      head([v IN [[CASE WHEN g[1] >= 0 THEN rg[g[1]] ELSE g[2] END,
                   CASE WHEN g[3] >= 0 THEN rg[g[3]] ELSE g[4] END]] |
      CASE g[0]
        WHEN 0 THEN {ip: [x IN [0, 1] | CASE x WHEN p THEN s.ip[x] + 1 ELSE s.ip[x] END], r: s.r, done: false,
                     q: [x IN [0, 1] | CASE x WHEN o THEN s.q[x] + [v[0]] ELSE s.q[x] END], sent: s.sent + p}
        WHEN 6 THEN {ip: [x IN [0, 1] | CASE x WHEN p THEN s.ip[x] + CASE WHEN v[0] > 0 THEN v[1] ELSE 1 END ELSE s.ip[x] END],
                     r: s.r, q: s.q, sent: s.sent, done: false}
        ELSE {ip: [x IN [0, 1] | CASE x WHEN p THEN s.ip[x] + 1 ELSE s.ip[x] END], sent: s.sent, done: false,
              q: CASE g[0] WHEN 5 THEN [x IN [0, 1] | CASE x WHEN p THEN s.q[x][1..] ELSE s.q[x] END] ELSE s.q END,
              r: [x IN [0, 1] | CASE x WHEN p THEN
                   [j IN range(0, size(rg) - 1) | CASE j WHEN g[1] THEN
                     CASE g[0] WHEN 1 THEN v[1] WHEN 2 THEN v[0] + v[1] WHEN 3 THEN v[0] * v[1]
                               WHEN 4 THEN v[0] % v[1] ELSE s.q[p][0] END
                   ELSE rg[j] END]
                 ELSE s.r[x] END]}
      END])])]) END])])]) END) END)
LET part2 = CASE WHEN run2.done THEN run2.sent END
RETURN part1, part2;
