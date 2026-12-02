// Advent of Code 2019 - Day 15: Oxygen System
// https://adventofcode.com/2019/day/15
// Intcode as on days 5, 7, 9, 11 and 13 (same interpreter text; state {mem, ip, rb, inq, outq, st}).
// The droid explores the whole maze by depth-first search with backtracking, as a reduce over moves: the state
// holds the machine, the position, the stack of directions taken, and the open and wall cells found (keys
// (x + 100) * 1000 + y + 100). Each move tries the first direction towards an unknown cell; when there is none it
// steps back along the stack; exploration ends when the stack is empty. Then one breadth-first search from the
// oxygen system over the open cells gives both answers: the level at which it reaches the start (part 1) and
// its last level (part 2: minutes to fill the area).
// Binding a value inside an expression uses reduce(r = null, x IN [value] | ...) (no deep copy, unlike head([...])).
// Example: the puzzle has no example program. examples/day15.txt is a MADE-UP Intcode program that plays the
// part 2 example map (droid started next to the top-left corner): 3 moves to the oxygen system, 4 minutes to fill.

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET dk = [0, -1, 1, -1000, 1000]
LET ex = reduce(e0 = {cpu: {mem: prog, ip: 0, rb: 0, inq: [], outq: [], st: 0}, p: 100100, stack: [], open: [100100],
                      walls: [], oxy: null, done: false}, _a IN range(1, 100) |
  CASE WHEN e0.done THEN e0 ELSE reduce(e = e0, _b IN range(1, 100) |
  CASE WHEN e.done THEN e ELSE
  reduce(r0 = null, nd IN [head([d IN [1, 2, 3, 4] WHERE NOT e.p + dk[d] IN e.open AND NOT e.p + dk[d] IN e.walls])] |
    CASE WHEN nd IS NULL AND size(e.stack) = 0 THEN {cpu: e.cpu, p: e.p, stack: [], open: e.open, walls: e.walls, oxy: e.oxy, done: true}
    ELSE
    reduce(r1 = null, mv IN [coalesce(nd, [0, 2, 1, 4, 3][e.stack[size(e.stack) - 1]])] |
    reduce(r2 = null, cpu IN [
      reduce(s0 = {mem: e.cpu.mem, ip: e.cpu.ip, rb: e.cpu.rb, inq: [mv], outq: [], st: 0}, _o IN range(1, 20) |
        CASE WHEN s0.st <> 0 THEN s0 ELSE reduce(s = s0, _ IN range(1, 100) |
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
      CASE cpu.outq[0]
        WHEN 0 THEN {cpu: cpu, p: e.p, stack: e.stack, open: e.open, walls: e.walls + [e.p + dk[mv]], oxy: e.oxy, done: false}
        ELSE {cpu: cpu, p: e.p + dk[mv],
              stack: CASE WHEN nd IS NULL THEN e.stack[0..size(e.stack) - 1] ELSE e.stack + [mv] END,
              open: CASE WHEN nd IS NULL THEN e.open ELSE e.open + [e.p + dk[mv]] END,
              walls: e.walls, oxy: CASE cpu.outq[0] WHEN 2 THEN e.p + dk[mv] ELSE e.oxy END, done: false}
      END))
    END)
  END) END)
LET fill = reduce(b = {seen: [ex.oxy], front: [ex.oxy], d: 0, p1: null}, _ IN range(1, 2000) |
  CASE WHEN size(b.front) = 0 THEN b ELSE
  reduce(r = null, nf IN [coll.distinct([q IN reduce(acc = [], f IN b.front | acc + [f - 1, f + 1, f - 1000, f + 1000])
                                         WHERE q IN ex.open AND NOT q IN b.seen])] |
    {seen: b.seen + nf, front: nf, d: CASE WHEN size(nf) > 0 THEN b.d + 1 ELSE b.d END,
     p1: CASE WHEN b.p1 IS NULL AND 100100 IN nf THEN b.d + 1 ELSE b.p1 END})
  END)
RETURN fill.p1 AS part1, fill.d AS part2, size(ex.open) AS open_cells, ex.done AS explored;
