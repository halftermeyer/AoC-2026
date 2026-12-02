// Advent of Code 2019 - Day 13: Care Package
// https://adventofcode.com/2019/day/13
// Intcode as on days 5, 7, 9 and 11 (same interpreter text; state {mem, ip, rb, inq, outq, st}, st 0 running,
// 1 waiting for input, 2 halted; steps run as an outer x inner reduce that skips once st <> 0).
// Part 1 runs the program once and counts the block tiles (type 2) among the output triples.
// Part 2 sets mem[0] = 2 and plays: a reduce over game ticks keeps the machine, the ball and paddle x and the
// score. Each tick feeds the joystick sign(ball - paddle) (nothing before the first frame is drawn), runs the
// machine until it asks for input again, and reads the new triples (x = -1 is the score). The final score is part 2.
// Binding a value inside an expression uses reduce(r = null, x IN [value] | ...) (no deep copy, unlike head([...])).
// Example: the puzzle has no example program. examples/day13.txt is a tiny MADE-UP program: it draws a paddle,
// a ball, two blocks and a wall, reads the joystick once and prints score 1000 + joystick (part 1: 2, part 2: 1001).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET screen = reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [], outq: [], st: 0}, _o IN range(1, 40) |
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
LET part1 = size([i IN range(0, size(screen.outq) / 3 - 1) WHERE screen.outq[3 * i + 2] = 2])
LET game = reduce(g0 = {cpu: {mem: [2] + prog[1..], ip: 0, rb: 0, inq: [], outq: [], st: 0}, ball: null, pad: null, score: 0},
                  _t IN range(1, 100) |
  CASE WHEN g0.cpu.st = 2 THEN g0 ELSE reduce(g = g0, _u IN range(1, 100) |
  CASE WHEN g.cpu.st = 2 THEN g ELSE
  reduce(r0 = null, cpu IN [
    reduce(s0 = {mem: g.cpu.mem, ip: g.cpu.ip, rb: g.cpu.rb, inq: [j IN [sign(g.ball - g.pad)] WHERE j IS NOT NULL], outq: [], st: 0}, _o IN range(1, 40) |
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
      ) END)] |
    reduce(h = {cpu: cpu, ball: g.ball, pad: g.pad, score: g.score}, i IN range(0, size(cpu.outq) / 3 - 1) |
      CASE
        WHEN cpu.outq[3 * i] = -1 THEN {cpu: cpu, ball: h.ball, pad: h.pad, score: cpu.outq[3 * i + 2]}
        WHEN cpu.outq[3 * i + 2] = 4 THEN {cpu: cpu, ball: cpu.outq[3 * i], pad: h.pad, score: h.score}
        WHEN cpu.outq[3 * i + 2] = 3 THEN {cpu: cpu, ball: h.ball, pad: cpu.outq[3 * i], score: h.score}
        ELSE h
      END))
  END) END)
RETURN part1, game.score AS part2;
