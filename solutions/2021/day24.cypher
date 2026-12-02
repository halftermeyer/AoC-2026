// Advent of Code 2021 - Day 24: Arithmetic Logic Unit
// https://adventofcode.com/2021/day/24
// MONAD is 14 blocks of 18 instructions that differ only by three constants: `div z A` (line 5), `add x B`
// (line 6) and `add y C` (line 16). z is a base-26 stack: a block with A = 1 pushes digit + C; a block with
// A = 26 pops the top (pushed by block i) and must not push again, which holds exactly when
// digit_j = digit_i + C_i + B_j. Pairing the blocks with a stack gives 7 constraints; each pair takes its largest
// (part 1) or smallest (part 2) digits. The last statement runs the ALU itself on both answers (z must be 0).
// Example: a made-up 14-block program of the same shape (the puzzle has no MONAD example):
// part 1 = 71299392976999, part 2 = 11187131811493.

CYPHER 25
LET L = [l IN split($data, '\n') WHERE trim(l) <> '']
LET blocks = [b IN range(0, size(L) / 18 - 1) |
  [toInteger(split(L[18 * b + 4], ' ')[2]), toInteger(split(L[18 * b + 5], ' ')[2]), toInteger(split(L[18 * b + 15], ' ')[2])]]
// pairs [push block i, pop block j, digit_j - digit_i]
LET pairs = reduce(s = {stack: [], pairs: []}, b IN range(0, size(blocks) - 1) |
  CASE blocks[b][0]
    WHEN 1 THEN {stack: s.stack + [b], pairs: s.pairs}
    ELSE {stack: s.stack[0..-1], pairs: s.pairs + [[s.stack[-1], b, blocks[s.stack[-1]][2] + blocks[b][1]]]}
  END).pairs
LET hi = [k IN range(0, size(blocks) - 1) |
  head([p IN pairs WHERE p[0] = k | CASE WHEN p[2] > 0 THEN 9 - p[2] ELSE 9 END] +
       [p IN pairs WHERE p[1] = k | CASE WHEN p[2] > 0 THEN 9 ELSE 9 + p[2] END])]
LET lo = [k IN range(0, size(blocks) - 1) |
  head([p IN pairs WHERE p[0] = k | CASE WHEN p[2] > 0 THEN 1 ELSE 1 - p[2] END] +
       [p IN pairs WHERE p[1] = k | CASE WHEN p[2] > 0 THEN 1 + p[2] ELSE 1 END])]
// check: run the ALU program on both model numbers (registers w, x, y, z, then the input pointer)
LET z = [digits IN [hi, lo] |
  reduce(r = [0, 0, 0, 0, 0], l IN L |
    [ins IN [split(l, ' ')] |
      [a IN [string.indexOf('wxyz', ins[1])] |
        CASE ins[0]
          WHEN 'inp' THEN [k IN range(0, 3) | CASE k WHEN a THEN digits[r[4]] ELSE r[k] END] + [r[4] + 1]
          ELSE [b IN [CASE WHEN ins[2] IN ['w', 'x', 'y', 'z'] THEN r[string.indexOf('wxyz', ins[2])] ELSE toInteger(ins[2]) END] |
            [k IN range(0, 3) | CASE k WHEN a THEN
              CASE ins[0]
                WHEN 'add' THEN r[a] + b
                WHEN 'mul' THEN r[a] * b
                WHEN 'div' THEN r[a] / b
                WHEN 'mod' THEN r[a] % b
                ELSE CASE WHEN r[a] = b THEN 1 ELSE 0 END
              END
            ELSE r[k] END] + [r[4]]][0]
        END][0]][0])[3]]
RETURN toInteger(reduce(t = '', d IN hi | t + toString(d))) AS part1,
       toInteger(reduce(t = '', d IN lo | t + toString(d))) AS part2,
       z[0] = 0 AND z[1] = 0 AS valid;
