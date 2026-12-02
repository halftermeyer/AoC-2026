// Advent of Code 2019 - Day 5: Sunny with a Chance of Asteroids
// https://adventofcode.com/2019/day/5
// Intcode (the interpreter shared by days 5, 7, 9 and 11): state {mem, ip, rb, inq, outq, st}, st 0 running,
// 1 waiting for input, 2 halted. One step decodes the opcode and the three parameter addresses (modes 0, 1, 2),
// reads two values, then either writes one cell (opcodes 1, 2, 7, 8 and 3, by slicing: mem[..a] + [v] + mem[a+1..],
// growing the memory with zeros past its end) or moves ip / rb / the queues. Steps run in an outer x inner reduce
// that skips once st <> 0. Part 1 runs with input 1, part 2 with input 5; the answer is the last output.
// Binding a value inside an expression uses reduce(r = null, x IN [value] | ...): head([x IN [value] | ...])
// would deep-copy the state map (and its memory list) at every level.
// Example: the page's echo program (3,0,4,0,99), run with inputs 7 and 8. Example 2: the page's larger program
// (999 / 1000 / 1001 for an input below / equal to / above 8), run with inputs 8 and 9.
// @example-params {in1: 7, in2: 8}
// @example2-params {in1: 8, in2: 9}

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET runs = [input IN [coalesce($in1, 1), coalesce($in2, 5)] |
  reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [input], outq: [], st: 0}, _o IN range(1, 100) |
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
  ) END)]
RETURN runs[0].outq[-1] AS part1, runs[1].outq[-1] AS part2, runs[0].outq AS diagnostics;
