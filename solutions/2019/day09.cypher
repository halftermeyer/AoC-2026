// Advent of Code 2019 - Day 9: Sensor Boost
// https://adventofcode.com/2019/day/9
// Intcode as on day 5 (state {mem, ip, rb, inq, outq, st}; relative mode 2 and opcode 9 move the relative base;
// writes past the end grow the memory with zeros). Part 1 runs with input 1, part 2 with input 2. Part 2 takes
// a few hundred thousand steps: outer 1000 x inner 1000 reduce, skipping once halted. The answers are the outputs
// joined with commas (a single number on a correct run).
// Binding a value inside an expression uses reduce(r = null, x IN [value] | ...): head([x IN [value] | ...])
// would deep-copy the state map (and its memory list) at every level.
// Example: the page's quine (outputs a copy of itself).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET runs = [input IN [1, 2] |
  reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [input], outq: [], st: 0}, _o IN range(1, 1000) |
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
RETURN string.join([x IN runs[0].outq | toString(x)], ',') AS part1, string.join([x IN runs[1].outq | toString(x)], ',') AS part2;
