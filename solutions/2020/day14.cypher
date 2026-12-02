// Advent of Code 2020 - Day 14: Docking Data
// https://adventofcode.com/2020/day/14
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: part 1 = 165 (part 2 is null: its masks float 34 bits). Example 2: part 2 = 208.

CYPHER 25
// no bitwise operators: 36-bit values are handled as lists of bits, with integer powers of two
LET pw = reverse(reduce(acc = [1], i IN range(1, 35) | acc + acc[-1] * 2))   // pw[i] = 2^(35 - i)
LET P = pw[0] * 2                                                            // 2^36
// one block per mask: [mask chars, [[address, value], ...]]
LET blocks = [b IN split($data, 'mask = ') WHERE trim(b) <> '' |
  reduce(x = null, ls IN [[l IN split(trim(b), '\n') WHERE trim(l) <> '' | trim(l)]] |
    [split(ls[0], ''),
     [m IN ls[1..] | [toInteger(split(split(m, '[')[1], ']')[0]), toInteger(split(m, '= ')[1])]]])]
// every write in order: [seq, mask chars, address, value]
LET flat = coll.flatten([b IN blocks | [w IN b[1] | [b[0], w[0], w[1]]]], 1)
LET writes = [k IN range(0, size(flat) - 1) | [k] + flat[k]]
// part 1: value masked bit by bit; the last write to an address wins
LET masked = [w IN writes | [w[2], reduce(v = 0, i IN range(0, 35) |
  v + pw[i] * CASE w[1][i] WHEN 'X' THEN (w[3] / pw[i]) % 2 ELSE toInteger(w[1][i]) END)]]
LET part1 = reduce(s = 0, k IN range(0, size(masked) - 1) |
  s + CASE WHEN masked[k][0] IN [m IN masked[k + 1..] | m[0]] THEN 0 ELSE masked[k][1] END)
// part 2: base address (1 bits set, X bits cleared), then every subset sum of the floating bits.
// The last write per address is the max of seq * 2^36 + value. Skipped (null) when a mask floats > 16 bits.
LET floating = coll.max([b IN blocks | size([c IN b[0] WHERE c = 'X'])])
CALL (writes, pw, P, floating) {
  UNWIND CASE WHEN floating <= 16 THEN writes ELSE [] END AS w
  LET base = reduce(v = 0, i IN range(0, 35) |
    v + pw[i] * CASE w[1][i] WHEN '0' THEN (w[2] / pw[i]) % 2 WHEN '1' THEN 1 ELSE 0 END)
  UNWIND reduce(acc = [base], i IN [i IN range(0, 35) WHERE w[1][i] = 'X'] |
    acc + [a IN acc | a + pw[i]]) AS addr
  WITH addr, max(w[0] * P + w[3]) AS last
  RETURN CASE WHEN floating <= 16 THEN sum(last % P) END AS part2
}
RETURN part1, part2;
