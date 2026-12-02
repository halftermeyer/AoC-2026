// Advent of Code 2019 - Day 25: Cryostasis
// https://adventofcode.com/2019/day/25
// Intcode as on the other 2019 days (same interpreter text; state {mem, ip, rb, inq, outq, st}). The game is played
// by commands fed as ASCII codes; outputs are decoded to text through the printable ASCII table as a list.
// 1. Exploration: a depth-first search with backtracking, one command per reduce step. The state holds the machine,
//    a stack of frames {doors left to try, door back, door taken}, the rooms seen and a queue of commands to send
//    first (takes, steps back). On a new room the droid takes every item except the five well-known dangerous ones
//    (giant electromagnet, infinite loop, molten lava, photons, escape pod); the Security Checkpoint is not
//    explored further: its path from the start and the door to the pressure-sensitive floor are recorded.
// 2. Walk back to the checkpoint along that path (all commands in one input).
// 3. Try the item subsets in Gray code order (one drop or take between neighbours). The floor says whether the
//    droid is lighter or heavier than the others: a subset that is too light rules out its subsets, one that is
//    too heavy rules out its supersets, so pruned subsets are skipped (subsets as 0/1 lists: no bitwise operators).
//    The password is the number in the message that lets the droid through.
// Binding a value inside an expression uses reduce(r = null, x IN [value] | ...) (no deep copy, unlike head([...])).
// Example: none (the puzzle has no example program, and a made-up text adventure in Intcode would be a project of
// its own). Day 25 has a single puzzle; its second star needs every other star of the year.

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET asc = split(' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~', '')
LET bad = ['giant electromagnet', 'infinite loop', 'molten lava', 'photons', 'escape pod']
LET dirs = ['north', 'south', 'east', 'west']
LET opp = ['south', 'north', 'west', 'east']
LET boot = reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [], outq: [], st: 0}, _o IN range(1, 100) |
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
LET t0 = string.join([c IN boot.outq | CASE c WHEN 10 THEN '\n' ELSE asc[c - 32] END], '')
LET ex = reduce(e0 = {cpu: boot, stack: [{doors: [l IN split(split(split(t0, 'Doors here lead:\n')[1], '\n\n')[0], '\n') | substring(l, 2)],
                                           back: null, dir: null}],
                      seen: [split(split(t0, '== ')[1], ' ==')[0]],
                      cmds: CASE WHEN t0 CONTAINS 'Items here:' THEN [l IN split(split(split(t0, 'Items here:\n')[1], '\n\n')[0], '\n')
                                 WHERE NOT substring(l, 2) IN bad | 'take ' + substring(l, 2)] ELSE [] END,
                      inv: CASE WHEN t0 CONTAINS 'Items here:' THEN [l IN split(split(split(t0, 'Items here:\n')[1], '\n\n')[0], '\n')
                                 WHERE NOT substring(l, 2) IN bad | substring(l, 2)] ELSE [] END,
                      cp: null, fd: null, done: false}, _a IN range(1, 20) |
  CASE WHEN e0.done THEN e0 ELSE reduce(e = e0, _b IN range(1, 50) |
  CASE
    WHEN e.done THEN e
    WHEN size(e.cmds) > 0 THEN
      {cpu: reduce(s0 = {mem: e.cpu.mem, ip: e.cpu.ip, rb: e.cpu.rb, inq: [ch IN split(e.cmds[0] + '\n', '') | CASE ch WHEN '\n' THEN 10 ELSE 32 + coll.indexOf(asc, ch) END], outq: [], st: 0}, _o IN range(1, 100) |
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
            ) END),
       stack: e.stack, seen: e.seen, cmds: e.cmds[1..], inv: e.inv, cp: e.cp, fd: e.fd, done: false}
    ELSE
    reduce(r0 = null, top IN [e.stack[size(e.stack) - 1]] |
      CASE WHEN size(top.doors) = 0 THEN
        CASE WHEN top.back IS NULL THEN {cpu: e.cpu, stack: e.stack, seen: e.seen, cmds: [], inv: e.inv, cp: e.cp, fd: e.fd, done: true}
        ELSE {cpu: reduce(s0 = {mem: e.cpu.mem, ip: e.cpu.ip, rb: e.cpu.rb, inq: [ch IN split(top.back + '\n', '') | CASE ch WHEN '\n' THEN 10 ELSE 32 + coll.indexOf(asc, ch) END], outq: [], st: 0}, _o IN range(1, 100) |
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
                ) END),
              stack: e.stack[0..size(e.stack) - 1], seen: e.seen, cmds: [], inv: e.inv, cp: e.cp, fd: e.fd, done: false}
        END
      ELSE
      reduce(r1 = null, d IN [top.doors[0]] |
      reduce(r2 = null, back IN [opp[coll.indexOf(dirs, d)]] |
      reduce(r3 = null, cpu IN [
        reduce(s0 = {mem: e.cpu.mem, ip: e.cpu.ip, rb: e.cpu.rb, inq: [ch IN split(d + '\n', '') | CASE ch WHEN '\n' THEN 10 ELSE 32 + coll.indexOf(asc, ch) END], outq: [], st: 0}, _o IN range(1, 100) |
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
      reduce(r4 = null, t IN [string.join([c IN cpu.outq | CASE c WHEN 10 THEN '\n' ELSE asc[c - 32] END], '')] |
      reduce(r5 = null, room IN [split(split(t, '== ')[1], ' ==')[0]] |
      reduce(r6 = null, doors IN [[l IN split(split(split(t, 'Doors here lead:\n')[1], '\n\n')[0], '\n') | substring(l, 2)]] |
      reduce(r7 = null, items IN [CASE WHEN t CONTAINS 'Items here:' THEN [l IN split(split(split(t, 'Items here:\n')[1], '\n\n')[0], '\n')
                                      WHERE NOT substring(l, 2) IN bad | substring(l, 2)] ELSE [] END] |
      reduce(r8 = null, stack1 IN [e.stack[0..size(e.stack) - 1] + [{doors: top.doors[1..], back: top.back, dir: top.dir}]] |
        CASE
          WHEN room IN e.seen THEN {cpu: cpu, stack: stack1, seen: e.seen, cmds: [back], inv: e.inv, cp: e.cp, fd: e.fd, done: false}
          WHEN room = 'Security Checkpoint' THEN
            {cpu: cpu, stack: stack1, seen: e.seen + [room], cmds: [back], inv: e.inv,
             cp: [f IN stack1 WHERE f.dir IS NOT NULL | f.dir] + [d], fd: head([x IN doors WHERE x <> back]), done: false}
          ELSE {cpu: cpu, stack: stack1 + [{doors: [x IN doors WHERE x <> back], back: back, dir: d}], seen: e.seen + [room],
                cmds: [i IN items | 'take ' + i], inv: e.inv + items, cp: e.cp, fd: e.fd, done: false}
        END))))))))
      END)
  END) END)
LET atcp = reduce(s0 = {mem: ex.cpu.mem, ip: ex.cpu.ip, rb: ex.cpu.rb, inq: [ch IN split(string.join(ex.cp, '\n') + '\n', '') | CASE ch WHEN '\n' THEN 10 ELSE 32 + coll.indexOf(asc, ch) END], outq: [], st: 0}, _o IN range(1, 200) |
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
LET k = size(ex.inv)
LET pow = [i IN range(0, k) | toInteger(2 ^ i)]
LET gray = [g IN range(0, pow[k] - 1) | [i IN range(0, k - 1) | (g / pow[i] + g / (2 * pow[i])) % 2]]
LET search = reduce(s0 = {cpu: atcp, held: [i IN range(0, k - 1) | 1], heavy: [], light: [], g: 0, tries: 0, ans: null}, _a IN range(1, 20) |
  CASE WHEN s0.ans IS NOT NULL OR s0.g >= pow[k] THEN s0 ELSE reduce(s = s0, _b IN range(1, 20) |
  CASE WHEN s.ans IS NOT NULL OR s.g >= pow[k] THEN s ELSE
  reduce(r0 = null, ng IN [head([g IN range(s.g, pow[k] - 1)
        WHERE size([h IN s.heavy WHERE size([i IN range(0, k - 1) WHERE h[i] > gray[g][i]]) = 0]) = 0
          AND size([l IN s.light WHERE size([i IN range(0, k - 1) WHERE gray[g][i] > l[i]]) = 0]) = 0])] |
    CASE WHEN ng IS NULL THEN {cpu: s.cpu, held: s.held, heavy: s.heavy, light: s.light, g: pow[k], tries: s.tries, ans: null} ELSE
    reduce(r1 = null, m IN [gray[ng]] |
    reduce(r2 = null, cmds IN [[i IN range(0, k - 1) WHERE s.held[i] = 1 AND m[i] = 0 | 'drop ' + ex.inv[i]] +
                               [i IN range(0, k - 1) WHERE s.held[i] = 0 AND m[i] = 1 | 'take ' + ex.inv[i]] + [ex.fd]] |
    reduce(r3 = null, cpu IN [
      reduce(s0 = {mem: s.cpu.mem, ip: s.cpu.ip, rb: s.cpu.rb, inq: [ch IN split(string.join(cmds, '\n') + '\n', '') | CASE ch WHEN '\n' THEN 10 ELSE 32 + coll.indexOf(asc, ch) END], outq: [], st: 0}, _o IN range(1, 200) |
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
    reduce(r4 = null, t IN [string.join([c IN cpu.outq | CASE c WHEN 10 THEN '\n' ELSE asc[c - 32] END], '')] |
      {cpu: cpu, held: m,
       heavy: CASE WHEN t CONTAINS 'lighter than the detected' THEN s.heavy + [m] ELSE s.heavy END,
       light: CASE WHEN t CONTAINS 'heavier than the detected' THEN s.light + [m] ELSE s.light END,
       g: ng + 1, tries: s.tries + 1,
       ans: CASE WHEN t CONTAINS 'typing ' THEN toInteger(split(split(t, 'typing ')[1], ' ')[0]) END}))))
    END)
  END) END)
RETURN search.ans AS part1, search.tries AS tries, size(ex.inv) AS items, size(ex.seen) AS rooms;
