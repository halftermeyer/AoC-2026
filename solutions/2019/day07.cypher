// Advent of Code 2019 - Day 7: Amplification Circuit
// https://adventofcode.com/2019/day/7
// Intcode as on days 5 and 9 (state {mem, ip, rb, inq, outq, st}; st 0 running, 1 waiting for input, 2 halted).
// The 120 phase orders are five nested UNWINDs with distinct digits. Part 1 chains five fresh runs. Part 2 keeps
// the five machines in a list and goes round them: each turn hands the current signal to the next amplifier,
// runs it until it waits for input or halts, and takes its output as the new signal, until amplifier E halts.
// Each run is an outer x inner reduce that skips once st <> 0. Binding a value inside an expression uses
// reduce(r = null, x IN [value] | ...): head([x IN [value] | ...]) would deep-copy the state map at every level.
// Example: the page's first program (43210). Example 2: the first feedback-loop program (part 2: 139629729).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
UNWIND [0, 5] AS base
UNWIND range(base, base + 4) AS p0
UNWIND range(base, base + 4) AS p1
UNWIND range(base, base + 4) AS p2
UNWIND range(base, base + 4) AS p3
UNWIND range(base, base + 4) AS p4
WITH prog, base, [p0, p1, p2, p3, p4] AS phases
WHERE size(coll.distinct(phases)) = 5
LET final = reduce(g = {cpus: [ph IN phases | {mem: prog, ip: 0, rb: 0, inq: [ph], outq: [], st: 0}], sig: 0, turn: 0},
  _t IN range(1, 1000) |
  CASE WHEN g.cpus[4].st = 2 OR (base = 0 AND g.turn = 5) THEN g ELSE
  reduce(r0 = null, cpu IN [
    reduce(s0 = {mem: g.cpus[g.turn % 5].mem, ip: g.cpus[g.turn % 5].ip, rb: g.cpus[g.turn % 5].rb,
                 inq: g.cpus[g.turn % 5].inq + [g.sig], outq: [],
                 st: CASE g.cpus[g.turn % 5].st WHEN 2 THEN 2 ELSE 0 END}, _o IN range(1, 100) |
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
    {cpus: [k IN range(0, 4) | CASE k WHEN g.turn % 5 THEN cpu ELSE g.cpus[k] END],
     sig: coalesce(cpu.outq[-1], g.sig), turn: g.turn + 1})
  END)
WITH base, max(final.sig) AS best
RETURN max(CASE base WHEN 0 THEN best END) AS part1, max(CASE base WHEN 5 THEN best END) AS part2;
