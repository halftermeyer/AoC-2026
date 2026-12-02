// Advent of Code 2019 - Day 23: Category Six
// https://adventofcode.com/2019/day/23
// Intcode as on days 5, 7, 9, 11, 13, 15, 17, 19 and 21 (same interpreter text; state {mem, ip, rb, inq, outq, st}).
// The 50 machines run in synchronous rounds (a reduce over rounds whose state holds the list of machines, the
// packets sent in the last round as a flat list [dest, x, y, ...], the NAT packet and the last Y it delivered).
// Each round every machine gets the packets addressed to it (or -1 when there are none) and runs until it asks
// for input again; their outputs make the next round's packets. Packets to 255 go to the NAT; the first Y it
// receives is part 1. A round in which nothing was delivered and nothing was sent is idle: the NAT then sends its
// packet to machine 0, and the first Y it delivers twice in a row is part 2.
// Binding a value inside an expression uses reduce(r = null, x IN [value] | ...) (no deep copy, unlike head([...])).
// Example: the puzzle has no example program. examples/day23.txt is a MADE-UP program: machine 0 sends a packet that
// goes round the chain 0 -> 1 -> ... -> 49 -> NAT, Y growing by one per hop up to 60 (part 1: 49, part 2: 60).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET net = reduce(n0 = {cpus: [i IN range(0, 49) | {mem: prog, ip: 0, rb: 0, inq: [i], outq: [], st: 0}], pkts: [],
                       nat: null, lasty: null, p1: null, p2: null, round: 0}, _a IN range(1, 20) |
  CASE WHEN n0.p2 IS NOT NULL THEN n0 ELSE reduce(n = n0, _b IN range(1, 50) |
  CASE WHEN n.p2 IS NOT NULL THEN n ELSE
  reduce(r0 = null, cpus IN [[i IN range(0, 49) |
      reduce(r1 = null, q IN [n.cpus[i].inq + reduce(acc = [], k IN range(0, size(n.pkts) / 3 - 1) |
                                CASE WHEN n.pkts[3 * k] = i THEN acc + [n.pkts[3 * k + 1], n.pkts[3 * k + 2]] ELSE acc END)] |
        reduce(s0 = {mem: n.cpus[i].mem, ip: n.cpus[i].ip, rb: n.cpus[i].rb, inq: CASE WHEN size(q) = 0 THEN [-1] ELSE q END, outq: [], st: 0}, _o IN range(1, 20) |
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
          ) END))]] |
  reduce(r2 = null, out IN [reduce(acc = [], c IN cpus | acc + c.outq)] |
  reduce(r3 = null, tonat IN [[k IN range(0, size(out) / 3 - 1) WHERE out[3 * k] = 255 | [out[3 * k + 1], out[3 * k + 2]]]] |
  reduce(r4 = null, nat IN [CASE WHEN size(tonat) > 0 THEN tonat[size(tonat) - 1] ELSE n.nat END] |
    CASE WHEN n.round > 0 AND size(out) = 0 AND size(n.pkts) = 0 AND nat IS NOT NULL
      THEN {cpus: cpus, pkts: [0] + nat, nat: nat, lasty: nat[1], p1: n.p1,
            p2: CASE WHEN nat[1] = n.lasty THEN nat[1] END, round: n.round + 1}
      ELSE {cpus: cpus, pkts: reduce(acc = [], k IN range(0, size(out) / 3 - 1) |
                                CASE WHEN out[3 * k] = 255 THEN acc ELSE acc + out[3 * k..3 * k + 3] END),
            nat: nat, lasty: n.lasty, p1: coalesce(n.p1, head(tonat)[1]), p2: null, round: n.round + 1}
    END))))
  END) END)
RETURN net.p1 AS part1, net.p2 AS part2, net.round AS rounds;
