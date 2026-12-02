// Advent of Code 2018 - Day 21: Chronal Conversion
// https://adventofcode.com/2018/day/21
// CS: reverse engineering + cycle detection (Floyd) | Graph: none
// The program halts only at `eqrr x 0 y`, when r0 equals the value x it has just computed. Read as code, it is
// x = f(x) with f(x): y = x OR 2^16 (bori), x = seed (the seti after the bori), then for each byte of y, low first:
// x = ((x + byte) AND mask) * mult AND mask (bani / muli). The constants are read from the program.
// No bitwise operators: the OR with a power of two and the ANDs with 2^k - 1 are done with / and %.
// Part 1: the first value checked, f(0). Part 2: the values checked are a_0 = f(0), a_{i+1} = f(a_i); the run that
// halts last uses the last new value before the sequence repeats. One reduce runs Floyd's cycle finding
// (phase 1: tortoise / hare meet; phase 2: walk to the start of the cycle; phase 3: go round it once and keep the
// value just before the start), applying f once per element of [t, h] per step so that f is written once.
// There is no example on the puzzle page.

CYPHER 25
LET prog = [l IN split(trim($data), '\n') WHERE trim(l) <> '' AND NOT l STARTS WITH '#' | split(trim(l), ' ')]
LET bi = head([i IN range(0, size(prog) - 1) WHERE prog[i][0] = 'bori'])
LET or1 = toInteger(prog[bi][2])
LET seed = toInteger(prog[bi + 1][1])
LET mult = toInteger(head([p IN prog WHERE p[0] = 'muli'])[2])
LET modm = coll.max([p IN prog WHERE p[0] = 'bani' | toInteger(p[2])]) + 1
LET a0 = reduce(st = [or1, seed, 0], i IN range(1, 8) |
  CASE WHEN st[2] = 1 THEN st ELSE
    [st[0] / 256, (((st[1] + st[0] % 256) % modm) * mult) % modm, CASE WHEN st[0] < 256 THEN 1 ELSE 0 END] END)[1]
// state: [phase, t, h, parity, m], phase 4 = done (t holds the answer)
LET res = reduce(s = [1, a0, a0, 0, -1], step IN range(1, 400000) |
  CASE WHEN s[0] = 4 THEN s ELSE
    head([fx IN [[x IN [s[1], s[2]] |
      reduce(st = [CASE WHEN (x / or1) % 2 = 1 THEN x ELSE x + or1 END, seed, 0], i IN range(1, 8) |
        CASE WHEN st[2] = 1 THEN st ELSE
          [st[0] / 256, (((st[1] + st[0] % 256) % modm) * mult) % modm, CASE WHEN st[0] < 256 THEN 1 ELSE 0 END] END)[1]]] |
      CASE s[0]
        // hare moves every step, tortoise every other step
        WHEN 1 THEN CASE
          WHEN s[3] = 1 AND fx[0] = fx[1] THEN CASE WHEN a0 = fx[1] THEN [3, a0, a0, 0, a0] ELSE [2, a0, fx[1], 0, -1] END
          WHEN s[3] = 1 THEN [1, fx[0], fx[1], 0, -1]
          ELSE [1, s[1], fx[1], 1, -1] END
        // both move one step until they meet at the start of the cycle
        WHEN 2 THEN CASE WHEN fx[0] = fx[1] THEN [3, fx[0], fx[0], 0, fx[0]] ELSE [2, fx[0], fx[1], 0, -1] END
        // go round the cycle; the value before coming back to its start is the answer
        ELSE CASE WHEN fx[1] = s[4] THEN [4, s[2], s[2], 0, s[4]] ELSE [3, s[1], fx[1], 0, s[4]] END
      END])
  END)
RETURN a0 AS part1, CASE WHEN res[0] = 4 THEN res[1] END AS part2;
