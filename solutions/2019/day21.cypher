// Advent of Code 2019 - Day 21: Springdroid Adventure
// https://adventofcode.com/2019/day/21
// Intcode as on days 5, 7, 9, 11, 13, 15, 17 and 19 (same interpreter text; state {mem, ip, rb, inq, outq, st}).
// The springscript programs are just ASCII input. Part 1 (WALK): jump if there is a hole at A, B or C and ground
// at D. Part 2 (RUN): the same, and only if after landing on D the droid can either step to E or jump again to H.
//   J = (!A | !B | !C) & D          J = (!A | !B | !C) & D & (E | H)
// The answer is the last output (the hull damage, a value beyond ASCII). Characters -> codes go through the
// printable ASCII table as a list (no ord in Cypher).
// Example: the puzzle has no example program. examples/day21.txt is a MADE-UP program that reads the script up to
// the K of WALK or the U of RUN and prints the sum of the codes read (part 1: 2901, part 2: 4550).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET asc = split(' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~', '')
UNWIND [[1, 'NOT A J\nNOT B T\nOR T J\nNOT C T\nOR T J\nAND D J\nWALK\n'],
        [2, 'NOT A J\nNOT B T\nOR T J\nNOT C T\nOR T J\nAND D J\nNOT E T\nNOT T T\nOR H T\nAND T J\nRUN\n']] AS job
LET run = reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [ch IN split(job[1], '') | CASE ch WHEN '\n' THEN 10 ELSE 32 + coll.indexOf(asc, ch) END], outq: [], st: 0}, _o IN range(1, 1000) |
  CASE WHEN s0.st <> 0 THEN s0 ELSE reduce(s = s0, _ IN range(1, 1000) |
      CASE WHEN s.st <> 0 THEN s ELSE
      reduce(r1 = null, c IN [s.mem[s.ip]] |
      reduce(r2 = null, a IN [[CASE c / 100 % 10 WHEN 0 THEN s.mem[s.ip + 1] WHEN 1 THEN s.ip + 1 ELSE s.rb + s.mem[s.ip + 1] END,
                   CASE c / 1000 % 10 WHEN 0 THEN s.mem[s.ip + 2] WHEN 1 THEN s.ip + 2 ELSE s.rb + s.mem[s.ip + 2] END,
                   CASE c / 10000 % 10 WHEN 0 THEN s.mem[s.ip + 3] WHEN 1 THEN s.ip + 3 ELSE s.rb + s.mem[s.ip + 3] END]] |
      reduce(r3 = null, v IN [[coalesce(s.mem[a[0]], 0), coalesce(s.mem[a[1]], 0)]] |
      reduce(r4 = null, w IN [CASE c % 100
                    WHEN 1 THEN [a[2], v[0] + v[1], s.ip + 4]
                    WHEN 2 THEN [a[2], v[0] * v[1], s.ip + 4]
                    WHEN 7 THEN [a[2], CASE WHEN v[0] < v[1] THEN 1 ELSE 0 END, s.ip + 4]
                    WHEN 8 THEN [a[2], CASE WHEN v[0] = v[1] THEN 1 ELSE 0 END, s.ip + 4]
                    WHEN 3 THEN CASE WHEN size(s.inq) > 0 THEN [a[0], s.inq[0], s.ip + 2] END
                  END] |
        CASE
          WHEN w IS NOT NULL THEN
            {mem: CASE WHEN w[0] < size(s.mem) THEN s.mem[..w[0]] + [w[1]] + s.mem[w[0] + 1..]
                       ELSE s.mem + [z IN range(size(s.mem), w[0] - 1) | 0] + [w[1]] END,
             ip: w[2], rb: s.rb, inq: CASE c % 100 WHEN 3 THEN s.inq[1..] ELSE s.inq END, outq: s.outq, st: 0}
          WHEN c % 100 = 3 THEN {mem: s.mem, ip: s.ip, rb: s.rb, inq: s.inq, outq: s.outq, st: 1}
          WHEN c % 100 = 4 THEN {mem: s.mem, ip: s.ip + 2, rb: s.rb, inq: s.inq, outq: s.outq + [v[0]], st: 0}
          WHEN c % 100 = 5 THEN {mem: s.mem, ip: CASE WHEN v[0] <> 0 THEN v[1] ELSE s.ip + 3 END, rb: s.rb, inq: s.inq, outq: s.outq, st: 0}
          WHEN c % 100 = 6 THEN {mem: s.mem, ip: CASE WHEN v[0] = 0 THEN v[1] ELSE s.ip + 3 END, rb: s.rb, inq: s.inq, outq: s.outq, st: 0}
          WHEN c % 100 = 9 THEN {mem: s.mem, ip: s.ip + 2, rb: s.rb + v[0], inq: s.inq, outq: s.outq, st: 0}
          ELSE {mem: s.mem, ip: s.ip, rb: s.rb, inq: s.inq, outq: s.outq, st: 2}
        END) ) ) ) END
  ) END)
LET last = run.outq[size(run.outq) - 1]
WITH job[0] AS part, CASE WHEN last > 127 THEN last END AS damage,
     CASE WHEN last <= 127 THEN string.join([c IN run.outq | CASE c WHEN 10 THEN '\n' ELSE coalesce(asc[c - 32], '?') END], '') END AS fell
RETURN max(CASE part WHEN 1 THEN damage END) AS part1, max(CASE part WHEN 2 THEN damage END) AS part2, collect(fell) AS falls;
