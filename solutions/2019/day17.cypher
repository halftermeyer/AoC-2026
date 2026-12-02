// Advent of Code 2019 - Day 17: Set and Forget
// https://adventofcode.com/2019/day/17
// Intcode as on days 5, 7, 9, 11, 13 and 15 (same interpreter text; state {mem, ip, rb, inq, outq, st}).
// Part 1 runs the camera program, turns its ASCII output into rows (padded with a border of '.'), and sums
// x * y over the scaffold cells whose four neighbours are scaffold.
// Part 2 walks the scaffold from the robot (turn to the side that has scaffold, go straight as far as possible,
// repeat), giving tokens like 'L,10'. The compression into A/B/C tries every prefix length for A (from the start),
// then for B (where repeated A's stop), then for C (where A's and B's stop), keeps the combinations whose routines
// fit in 20 characters and tile the whole path in at most 10 calls (greedy A, then B, then C), and takes the first.
// The movement program is fed as ASCII codes (no video feed) to the program with mem[0] = 2; the last output is
// the dust. Characters <-> codes go through the printable ASCII table as a list (no chr / ord in Cypher).
// Binding a value inside an expression uses reduce(r = null, x IN [value] | ...) (no deep copy, unlike head([...])).
// Example: the puzzle has no example program. examples/day17.txt is a MADE-UP Intcode program that prints the
// page's part 1 map (robot turned to face '>' so the path starts with a turn; part 1: 76); with mem[0] = 2 it reads
// five lines of input and prints the sum of their codes (part 2: depends on the routines found, here 2351).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
LET asc = split(' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~', '')
LET cam = reduce(s0 = {mem: prog, ip: 0, rb: 0, inq: [], outq: [], st: 0}, _o IN range(1, 200) |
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
LET lines = [l IN split(trim(string.join([c IN cam.outq | CASE c WHEN 10 THEN '\n' ELSE asc[c - 32] END], '')), '\n') WHERE l <> '']
LET W = size(lines[0]) + 2
LET border = string.join([i IN range(1, W) | '.'], '')
LET raw = [border] + [l IN lines | '.' + l + '.'] + [border]
LET H = size(raw)
LET flat = string.join(raw, '')
LET ri = head([i IN range(0, size(flat) - 1) WHERE substring(flat, i, 1) IN ['^', '>', 'v', '<']])
LET d0 = coll.indexOf(['^', '>', 'v', '<'], substring(flat, ri, 1))
LET rows = [r IN raw | replace(replace(replace(replace(r, '^', '#'), '>', '#'), 'v', '#'), '<', '#')]
LET part1 = reduce(t = 0, y IN range(1, H - 2) | t + reduce(u = 0, x IN range(1, W - 2) |
  u + CASE WHEN substring(rows[y], x, 1) = '#' AND substring(rows[y], x - 1, 1) = '#' AND substring(rows[y], x + 1, 1) = '#'
                AND substring(rows[y - 1], x, 1) = '#' AND substring(rows[y + 1], x, 1) = '#' THEN (x - 1) * (y - 1) ELSE 0 END))
LET DX = [0, 1, 0, -1]
LET DY = [-1, 0, 1, 0]
LET walk = reduce(w = {x: ri % W, y: ri / W, d: d0, toks: [], done: false}, _ IN range(1, 300) |
  CASE WHEN w.done THEN w ELSE
  reduce(r1 = null, nd IN [CASE WHEN substring(rows[w.y + DY[(w.d + 3) % 4]], w.x + DX[(w.d + 3) % 4], 1) = '#' THEN (w.d + 3) % 4
                                WHEN substring(rows[w.y + DY[(w.d + 1) % 4]], w.x + DX[(w.d + 1) % 4], 1) = '#' THEN (w.d + 1) % 4 END] |
    CASE WHEN nd IS NULL THEN {x: w.x, y: w.y, d: w.d, toks: w.toks, done: true} ELSE
    reduce(r2 = null, n IN [reduce(k = 0, _s IN range(1, 200) |
                              CASE WHEN substring(rows[w.y + DY[nd] * (k + 1)], w.x + DX[nd] * (k + 1), 1) = '#' THEN k + 1 ELSE k END)] |
      {x: w.x + DX[nd] * n, y: w.y + DY[nd] * n, d: nd,
       toks: w.toks + [CASE nd WHEN (w.d + 3) % 4 THEN 'L' ELSE 'R' END + ',' + toString(n)], done: false})
    END)
  END)
LET toks = walk.toks
LET n = size(toks)
UNWIND range(1, 10) AS la
LET A = toks[0..la]
WITH * WHERE size(string.join(A, ',')) <= 20
LET pB = reduce(p = 0, _ IN range(1, n) | CASE WHEN toks[p..p + la] = A THEN p + la ELSE p END)
UNWIND range(1, 10) AS lb
LET B = toks[pB..pB + lb]
WITH * WHERE size(B) = lb AND size(string.join(B, ',')) <= 20
LET pC = reduce(p = pB, _ IN range(1, n) |
  CASE WHEN toks[p..p + la] = A THEN p + la WHEN toks[p..p + lb] = B THEN p + lb ELSE p END)
UNWIND range(1, 10) AS lc
LET C = toks[pC..pC + lc]
WITH * WHERE size(C) = lc AND size(string.join(C, ',')) <= 20
LET t = reduce(m = {p: 0, main: []}, _ IN range(1, n) |
  CASE WHEN toks[m.p..m.p + la] = A THEN {p: m.p + la, main: m.main + ['A']}
       WHEN toks[m.p..m.p + lb] = B THEN {p: m.p + lb, main: m.main + ['B']}
       WHEN toks[m.p..m.p + lc] = C THEN {p: m.p + lc, main: m.main + ['C']}
       ELSE m END)
WITH * WHERE t.p = n AND size(t.main) <= 10
WITH prog, asc, part1, t.main AS main, A, B, C ORDER BY la, lb, lc LIMIT 1
LET input = string.join(main, ',') + '\n' + string.join(A, ',') + '\n' + string.join(B, ',') + '\n' + string.join(C, ',') + '\nn\n'
LET dust = reduce(s0 = {mem: [2] + prog[1..], ip: 0, rb: 0, inq: [ch IN split(input, '') | CASE ch WHEN '\n' THEN 10 ELSE 32 + coll.indexOf(asc, ch) END], outq: [], st: 0}, _o IN range(1, 200) |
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
RETURN part1, dust.outq[size(dust.outq) - 1] AS part2, string.join(main, ',') AS main_routine;
