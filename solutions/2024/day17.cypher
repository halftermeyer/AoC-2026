// Advent of Code 2024 - Day 17: Chronospatial Computer
// https://adventofcode.com/2024/day/17
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: the machine state is one list [ip, A, B, C, outputs...] folded by a reduce (chunks of 50 steps,
// no-op once halted). No bitwise operators: 2^k comes from a precomputed integer list P, shifts are integer
// divisions by P[k], XOR adds P[k] for every bit k where (a / P[k]) % 2 differs.
// Part 2: the program is a loop that outputs one 3-bit value and shifts A right by 3, so A is built from its
// highest 3 bits down: the candidates for the program's last i outputs are c * 8 + d (d in 0..7) for every
// candidate c of the last i - 1 outputs, kept when running the machine on them outputs exactly that suffix.

// part 1
CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '']
LET reg = [i IN range(0, 2) | toInteger(trim(split(lines[i], ':')[1]))]
LET prog = [x IN split(trim(split(lines[3], ':')[1]), ',') | toInteger(x)]
LET P = reduce(p = [1], i IN range(1, 62) | p + [p[-1] * 2])
LET fin = reduce(s0 = [0] + reg, chunk IN range(1, 40) | CASE WHEN s0[0] >= size(prog) THEN s0 ELSE
  reduce(s = s0, step IN range(1, 50) | CASE WHEN s[0] >= size(prog) THEN s ELSE
    head([l IN [prog[s[0] + 1]] | head([c IN [CASE l WHEN 4 THEN s[1] WHEN 5 THEN s[2] WHEN 6 THEN s[3] ELSE l END] |
      CASE prog[s[0]]
        WHEN 0 THEN [s[0] + 2, CASE WHEN c > 61 THEN 0 ELSE s[1] / P[c] END] + s[2..]
        WHEN 1 THEN [s[0] + 2, s[1], reduce(x = 0, k IN range(0, 52) |
                       x + CASE WHEN (s[2] / P[k]) % 2 = (l / P[k]) % 2 THEN 0 ELSE P[k] END)] + s[3..]
        WHEN 2 THEN [s[0] + 2, s[1], c % 8] + s[3..]
        WHEN 3 THEN CASE WHEN s[1] = 0 THEN [s[0] + 2] + s[1..] ELSE [l] + s[1..] END
        WHEN 4 THEN [s[0] + 2, s[1], reduce(x = 0, k IN range(0, 52) |
                       x + CASE WHEN (s[2] / P[k]) % 2 = (s[3] / P[k]) % 2 THEN 0 ELSE P[k] END)] + s[3..]
        WHEN 5 THEN [s[0] + 2] + s[1..] + [c % 8]
        WHEN 6 THEN [s[0] + 2, s[1], CASE WHEN c > 61 THEN 0 ELSE s[1] / P[c] END] + s[3..]
        ELSE [s[0] + 2, s[1], s[2], CASE WHEN c > 61 THEN 0 ELSE s[1] / P[c] END] + s[4..] END])]) END) END)
RETURN string.join([x IN fin[4..] | toString(x)], ',') AS part1;

// part 2
CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '']
LET reg = [i IN range(0, 2) | toInteger(trim(split(lines[i], ':')[1]))]
LET prog = [x IN split(trim(split(lines[3], ':')[1]), ',') | toInteger(x)]
LET P = reduce(p = [1], i IN range(1, 62) | p + [p[-1] * 2])
LET cands = reduce(cs = [0], i IN range(size(prog) - 1, 0, -1) |
  [a IN coll.flatten([c IN cs | [d IN range(0, 7) | c * 8 + d]]) WHERE
    reduce(s0 = [0, a] + reg[1..], chunk IN range(1, 40) | CASE WHEN s0[0] >= size(prog) THEN s0 ELSE
    reduce(s = s0, step IN range(1, 50) | CASE WHEN s[0] >= size(prog) THEN s ELSE
      head([l IN [prog[s[0] + 1]] | head([c IN [CASE l WHEN 4 THEN s[1] WHEN 5 THEN s[2] WHEN 6 THEN s[3] ELSE l END] |
        CASE prog[s[0]]
          WHEN 0 THEN [s[0] + 2, CASE WHEN c > 61 THEN 0 ELSE s[1] / P[c] END] + s[2..]
          WHEN 1 THEN [s[0] + 2, s[1], reduce(x = 0, k IN range(0, 52) |
                         x + CASE WHEN (s[2] / P[k]) % 2 = (l / P[k]) % 2 THEN 0 ELSE P[k] END)] + s[3..]
          WHEN 2 THEN [s[0] + 2, s[1], c % 8] + s[3..]
          WHEN 3 THEN CASE WHEN s[1] = 0 THEN [s[0] + 2] + s[1..] ELSE [l] + s[1..] END
          WHEN 4 THEN [s[0] + 2, s[1], reduce(x = 0, k IN range(0, 52) |
                         x + CASE WHEN (s[2] / P[k]) % 2 = (s[3] / P[k]) % 2 THEN 0 ELSE P[k] END)] + s[3..]
          WHEN 5 THEN [s[0] + 2] + s[1..] + [c % 8]
          WHEN 6 THEN [s[0] + 2, s[1], CASE WHEN c > 61 THEN 0 ELSE s[1] / P[c] END] + s[3..]
          ELSE [s[0] + 2, s[1], s[2], CASE WHEN c > 61 THEN 0 ELSE s[1] / P[c] END] + s[4..] END])]) END) END)[4..]
    = prog[i..]])
RETURN coll.min([a IN cands WHERE a > 0]) AS part2;
