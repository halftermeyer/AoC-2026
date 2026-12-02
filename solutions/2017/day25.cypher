// Advent of Code 2017 - Day 25: The Halting Problem
// https://adventofcode.com/2017/day/25
// CS: Turing machine, tape as two bit stacks | Graph: none
// The tape is split at the cursor into a left and a right stack of bits. Each stack keeps its nearest cells in
// an integer (bit 0 = next cell, up to 60 bits) and its farther cells in a list of 30-bit chunks (last = nearest).
// The inner reduce runs steps on integers only (no list is copied) until a near stack is empty or full; the
// outer step then moves one 30-bit chunk between the near integer and the chunk list (0 past the written tape).

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET lastWord = [l IN lines | head([w IN [split(l, ' ')] | replace(replace(w[size(w) - 1], '.', ''), ':', '')])]
LET states = [i IN range(0, size(lines) - 1) WHERE lines[i] STARTS WITH 'In state' | lastWord[i]]
LET start = coll.indexOf(states, lastWord[0])
LET N = toInteger(split(lines[1], ' ')[5])
LET writes = [i IN range(0, size(lines) - 1) WHERE lines[i] STARTS WITH '- Write' | toInteger(lastWord[i])]
LET moves = [i IN range(0, size(lines) - 1) WHERE lines[i] STARTS WITH '- Move' | CASE lastWord[i] WHEN 'right' THEN 1 ELSE -1 END]
LET nexts = [i IN range(0, size(lines) - 1) WHERE lines[i] STARTS WITH '- Continue' | coll.indexOf(states, lastWord[i])]
// rule for (state s, current value c) at index 2 * s + c: [write, move, next state]
LET rules = [i IN range(0, size(writes) - 1) | [writes[i], moves[i], nexts[i]]]
LET H = 1073741824
LET fin = reduce(a0 = {s: start, c: 0, L: 0, nl: 30, R: 0, nr: 30, k: 0, LF: [], RF: []}, _x IN range(1, 1000) |
  CASE WHEN a0.k >= N THEN a0 ELSE
  reduce(a = a0, _y IN range(1, 1000) |
    CASE WHEN a.k >= N THEN a ELSE
    // rebalance both stacks to 0 < n < 60
    head([lb IN [CASE WHEN a.nl >= 60 THEN [a.L % H, 30, a.LF + [a.L / H]]
                      WHEN a.nl = 0 THEN [coalesce(a.LF[-1], 0), 30, a.LF[0..-1]] ELSE [a.L, a.nl, a.LF] END] |
    head([rb IN [CASE WHEN a.nr >= 60 THEN [a.R % H, 30, a.RF + [a.R / H]]
                      WHEN a.nr = 0 THEN [coalesce(a.RF[-1], 0), 30, a.RF[0..-1]] ELSE [a.R, a.nr, a.RF] END] |
    head([t IN [reduce(t = {s: a.s, c: a.c, L: lb[0], nl: lb[1], R: rb[0], nr: rb[1], k: a.k}, _z IN range(1, 64) |
        CASE WHEN t.k >= N OR t.nl = 0 OR t.nl = 60 OR t.nr = 0 OR t.nr = 60 THEN t ELSE
        head([r IN [rules[2 * t.s + t.c]] |
          CASE r[1] WHEN 1
            THEN {s: r[2], c: t.R % 2, L: t.L * 2 + r[0], nl: t.nl + 1, R: t.R / 2, nr: t.nr - 1, k: t.k + 1}
            ELSE {s: r[2], c: t.L % 2, R: t.R * 2 + r[0], nr: t.nr + 1, L: t.L / 2, nl: t.nl - 1, k: t.k + 1}
          END]) END)] |
      {s: t.s, c: t.c, L: t.L, nl: t.nl, R: t.R, nr: t.nr, k: t.k, LF: lb[2], RF: rb[2]}])])]) END) END)
LET part1 = CASE WHEN fin.k = N THEN
  fin.c + reduce(o = 0, v IN [fin.L, fin.R] + fin.LF + fin.RF | o + reduce(b = 0, j IN range(0, 61) | b + (v / toInteger(2 ^ j)) % 2)) END
RETURN part1;
