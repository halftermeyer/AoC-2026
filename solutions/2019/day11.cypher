// Advent of Code 2019 - Day 11: Space Police
// https://adventofcode.com/2019/day/11
// Intcode as on days 5, 7 and 9 (state {mem, ip, rb, inq, outq, st}; st 0 running, 1 waiting for input, 2 halted).
// The robot is a reduce over moves (outer x inner, skipping once the program halts) whose state holds the machine,
// the painted panels (keys (x + 50000) * 100000 + y + 50000 and their colours, two parallel lists found with
// coll.indexOf) and the position and heading. Each move feeds the panel's colour, runs the machine until it waits
// for input again (a colour and a turn come out), paints, turns and steps. Part 1 starts on black and counts the
// painted panels; part 2 starts on white and reads the white panels as capital letters (Advent of Code font, as
// in 2016 day 8). Binding a value inside an expression uses reduce(r = null, x IN [value] | ...), which does not
// copy the state the way head([x IN [value] | ...]) does.
// Example: the page's robot outputs, replayed by a small synthetic program that reads one input before each pair
// (part 1: 6 panels; it has no part 2).

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(trim(x))]
UNWIND [0, 1] AS start
LET robot = reduce(g0 = {cpu: {mem: prog, ip: 0, rb: 0, inq: [], outq: [], st: 0},
                         keys: [5000050000], cols: [start], x: 0, y: 0, d: 0}, _m IN range(1, 100) |
  CASE WHEN g0.cpu.st = 2 THEN g0 ELSE reduce(g = g0, _n IN range(1, 1000) |
  CASE WHEN g.cpu.st = 2 THEN g ELSE
  reduce(r0 = null, cur IN [coll.indexOf(g.keys, (g.x + 50000) * 100000 + g.y + 50000)] |
  reduce(r1 = null, cpu IN [
    reduce(s0 = {mem: g.cpu.mem, ip: g.cpu.ip, rb: g.cpu.rb, inq: [CASE WHEN cur >= 0 THEN g.cols[cur] ELSE 0 END],
                 outq: [], st: CASE g.cpu.st WHEN 2 THEN 2 ELSE 0 END}, _o IN range(1, 20) |
      CASE WHEN s0.st <> 0 THEN s0 ELSE reduce(s = s0, _ IN range(1, 50) |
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
    CASE WHEN size(cpu.outq) < 2 THEN {cpu: cpu, keys: g.keys, cols: g.cols, x: g.x, y: g.y, d: g.d} ELSE
    reduce(r2 = null, nd IN [(g.d + CASE cpu.outq[1] WHEN 0 THEN 3 ELSE 1 END) % 4] |
      {cpu: cpu,
       keys: CASE WHEN cur >= 0 THEN g.keys ELSE g.keys + [(g.x + 50000) * 100000 + g.y + 50000] END,
       cols: CASE WHEN cur >= 0 THEN g.cols[..cur] + [cpu.outq[0]] + g.cols[cur + 1..] ELSE g.cols + [cpu.outq[0]] END,
       x: g.x + [0, 1, 0, -1][nd], y: g.y + [-1, 0, 1, 0][nd], d: nd})
    END))
  END) END)
LET white = [i IN range(0, size(robot.keys) - 1) WHERE robot.cols[i] = 1 |
  [robot.keys[i] / 100000 - 50000, robot.keys[i] % 100000 - 50000]]
LET x0 = coll.min([p IN white | p[0]])
LET y0 = coll.min([p IN white | p[1]])
LET rows = [y IN range(y0, coll.max([p IN white | p[1]])) |
  string.join([x IN range(x0, coll.max([p IN white | p[0]])) | CASE WHEN [x, y] IN white THEN '#' ELSE '.' END], '')]
LET font = [['.##.#..##..######..##..#', 'A'], ['###.#..####.#..##..####.', 'B'], ['.##.#..##...#...#..#.##.', 'C'],
  ['#####...###.#...#...####', 'E'], ['#####...###.#...#...#...', 'F'], ['.##.#..##...#.###..#.###', 'G'],
  ['#..##..######..##..##..#', 'H'], ['.###..#...#...#...#..###', 'I'], ['..##...#...#...##..#.##.', 'J'],
  ['#..##.#.##..#.#.#.#.#..#', 'K'], ['#...#...#...#...#...####', 'L'], ['.##.#..##..##..##..#.##.', 'O'],
  ['###.#..##..####.#...#...', 'P'], ['###.#..##..####.#.#.#..#', 'R'], ['.####...#....##....####.', 'S'],
  ['#..##..##..##..##..#.##.', 'U'], ['#...#....#.#..#...#...#.', 'Y'], ['####...#..#..#..#...####', 'Z']]
LET letters = string.join([k IN range(0, (size(rows[0]) + 1) / 5 - 1) | coalesce(head([f IN font
  WHERE f[0] = string.join([r IN rows | substring(r + '....', 5 * k, 4)], '') | f[1]]), '?')], '')
WITH start, size(robot.keys) AS painted, CASE WHEN size(rows) = 6 THEN letters END AS letters, rows
RETURN max(CASE start WHEN 0 THEN painted END) AS part1, max(CASE start WHEN 1 THEN letters END) AS part2,
       collect(CASE start WHEN 1 THEN rows END)[0] AS rows;
