// Advent of Code 2018 - Day 23: Experimental Emergency Teleportation  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2018/day/23
// AoC 2018 Day 23 Part 1 — Nanobot with largest radius, count bots in range
// Part 2 (new, not in the original): best-first search over boxes. A box's key is (number of bots whose range
// touches it: an upper bound for its points, then distance of its nearest point to 0,0,0, then size); pop the best
// box from a list (scan for the max key), split it in 8, until a 1x1x1 box comes out: its distance is the answer.

CYPHER 25
LET bots = [line IN split($data, '\n') WHERE size(line) > 0 |
  head([parts IN [split(replace(replace(line, 'pos=<', ''), '>', ''), ',')] |
    head([r_str IN [split(parts[3], '=')] |
      {x: toInteger(parts[0]), y: toInteger(parts[1]), z: toInteger(parts[2]), r: toInteger(r_str[1])}
    ])
  ])
]

LET strongest = reduce(b = bots[0], bot IN bots | CASE WHEN bot.r > b.r THEN bot ELSE b END)
LET in_range = size([bot IN bots WHERE abs(bot.x - strongest.x) + abs(bot.y - strongest.y) + abs(bot.z - strongest.z) <= strongest.r])

RETURN in_range AS part1;

// Part 2
CYPHER 25
LET bots = [line IN split($data, '\n') WHERE size(line) > 0 |
  [v IN split(replace(replace(replace(line, 'pos=<', ''), '>', ''), ' r=', ''), ',') | toInteger(v)]]
LET mn = [i IN range(0, 2) | reduce(m = bots[0][i], b IN bots | CASE WHEN b[i] < m THEN b[i] ELSE m END)]
LET ext = reduce(m = 1, i IN range(0, 2) | reduce(m2 = m, b IN bots | CASE WHEN b[i] - mn[i] + 1 > m2 THEN b[i] - mn[i] + 1 ELSE m2 END))
LET L = reduce(l = 0, _ IN range(1, 40) | CASE WHEN toInteger(2 ^ l) < ext THEN l + 1 ELSE l END)
LET D = toInteger(2 ^ 31) - 1
// box = [key, x, y, z, log2 size], key = bots touching * 2^36 + (D - distance to origin) * 32 + (31 - log2 size)
LET res = reduce(st = {q: [reduce(r = null, s IN [toInteger(2 ^ L)] |
      [size([b IN bots WHERE
          reduce(d = 0, i IN range(0, 2) | d + CASE WHEN b[i] < mn[i] THEN mn[i] - b[i] WHEN b[i] > mn[i] + s - 1 THEN b[i] - mn[i] - s + 1 ELSE 0 END) <= b[3]])
        * toInteger(2 ^ 36)
        + (D - reduce(d = 0, i IN range(0, 2) | d + CASE WHEN mn[i] > 0 THEN mn[i] WHEN mn[i] + s - 1 < 0 THEN -(mn[i] + s - 1) ELSE 0 END)) * 32
        + 31 - L, mn[0], mn[1], mn[2], L])], ans: null},
  blk IN range(1, 100) |
  CASE WHEN st.ans IS NOT NULL THEN st ELSE
  reduce(st2 = st, _ IN range(1, 100) |
    CASE WHEN st2.ans IS NOT NULL THEN st2 ELSE
    reduce(r = null, bi IN [reduce(bi = 0, i IN range(0, size(st2.q) - 1) | CASE WHEN st2.q[i][0] > st2.q[bi][0] THEN i ELSE bi END)] |
      reduce(r2 = null, top IN [st2.q[bi]] |
        CASE WHEN top[4] = 0 THEN {q: [], ans: D - (top[0] / 32) % toInteger(2 ^ 31)}
        ELSE reduce(r3 = null, h IN [toInteger(2 ^ (top[4] - 1))] |
          {ans: null, q: st2.q[0..bi] + st2.q[bi + 1..] +
            [k IN range(0, 7) | reduce(r4 = null, p IN [[top[1] + (k / 4) * h, top[2] + ((k / 2) % 2) * h, top[3] + (k % 2) * h]] |
              [size([b IN bots WHERE
                  reduce(d = 0, i IN range(0, 2) | d + CASE WHEN b[i] < p[i] THEN p[i] - b[i] WHEN b[i] > p[i] + h - 1 THEN b[i] - p[i] - h + 1 ELSE 0 END) <= b[3]])
                * toInteger(2 ^ 36)
                + (D - reduce(d = 0, i IN range(0, 2) | d + CASE WHEN p[i] > 0 THEN p[i] WHEN p[i] + h - 1 < 0 THEN -(p[i] + h - 1) ELSE 0 END)) * 32
                + 32 - top[4], p[0], p[1], p[2], top[4] - 1])]})
        END))
    END)
  END)
RETURN res.ans AS part2;
