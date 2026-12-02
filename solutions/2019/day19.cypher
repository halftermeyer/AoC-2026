// Advent of Code 2019 - Day 19: Tractor Beam
// https://adventofcode.com/2019/day/19
// Intcode as on days 5, 7, 9, 11, 13, 15 and 17 (same interpreter text; state {mem, ip, rb, inq, outq, st}).
// Every probe restarts the drone program with inputs [x, y] and reads its single output.
// Part 1: one probe per point of the 50 x 50 area, as rows (UNWIND), summed.
// Part 2: follow the beam's left edge downwards from y = 100 (a reduce over y; for each y, step x right from the
// previous left edge until the probe is pulled). The first y whose point (x + 99, y - 99) is also pulled has the
// 100 x 100 square with its bottom-left corner at (x, y); the answer is x * 10000 + y - 99.
// Example: the puzzle has no example program. examples/day19.txt is a MADE-UP program whose beam is
// 4y <= 5x and 4x <= 5y (part 1: 500, part 2: 3960396).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
UNWIND range(0, 49) AS px
UNWIND range(0, 49) AS py
LET probe = reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [px, py], outq: [], st: 0}, _o IN range(1, 10) |
  CASE WHEN s0.st <> 0 THEN s0 ELSE reduce(s = s0, _ IN range(1, 200) |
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
WITH prog, sum(probe.outq[0]) AS part1
LET edge = reduce(e0 = {x: 0, y: 100, ans: null}, _a IN range(1, 50) |
  CASE WHEN e0.ans IS NOT NULL THEN e0 ELSE reduce(e = e0, _b IN range(1, 100) |
  CASE WHEN e.ans IS NOT NULL THEN e ELSE
  reduce(r0 = null, lx IN [reduce(xs = {x: e.x, hit: false}, _c IN range(1, 500) |
      CASE WHEN xs.hit THEN xs ELSE
      reduce(r1 = null, pr IN [
        reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [xs.x, e.y], outq: [], st: 0}, _o IN range(1, 10) |
          CASE WHEN s0.st <> 0 THEN s0 ELSE reduce(s = s0, _ IN range(1, 200) |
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
        CASE pr.outq[0] WHEN 1 THEN {x: xs.x, hit: true} ELSE {x: xs.x + 1, hit: false} END)
      END).x] |
    reduce(r2 = null, pr IN [
      reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [lx + 99, e.y - 99], outq: [], st: 0}, _o IN range(1, 10) |
        CASE WHEN s0.st <> 0 THEN s0 ELSE reduce(s = s0, _ IN range(1, 200) |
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
      {x: lx, y: e.y + 1, ans: CASE pr.outq[0] WHEN 1 THEN lx * 10000 + e.y - 99 END}))
  END) END)
RETURN part1, edge.ans AS part2;
