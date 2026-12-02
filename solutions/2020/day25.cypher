// Advent of Code 2020 - Day 25: Combo Breaker
// https://adventofcode.com/2020/day/25
// $data = puzzle input. Statements end with ';' at end of line.
// Example (5764801, 17807724): part 1 = 14897079 (loop sizes 8 and 11).
// The card's loop size is a discrete logarithm: 7^loop = cardKey mod 20201227. Baby-step giant-step with
// m = 4495 (> sqrt(p)): baby steps 7^j for j < m in a list, giant steps cardKey * 7^(-m i) looked up with
// coll.indexOf. The encryption key is doorKey^loop mod p (square-and-multiply).

CYPHER 25
LET keys = [l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(l))]
LET p = 20201227
LET m = 4495
LET baby = reduce(b = [1], j IN range(1, m - 1) | b + (b[-1] * 7) % p)
// 7^(-m) = 7^(p - 1 - m) mod p (Fermat), by square-and-multiply: state [result, base, exponent]
LET inv = reduce(s = [1, 7, p - 1 - m], i IN range(1, 40) |
  [CASE WHEN s[2] % 2 = 1 THEN (s[0] * s[1]) % p ELSE s[0] END, (s[1] * s[1]) % p, s[2] / 2])[0]
// giant steps: state [gamma, loop size or -1]
LET loop = reduce(s = [keys[0], -1], i IN range(0, m) |
  CASE WHEN s[1] >= 0 THEN s
       WHEN coll.indexOf(baby, s[0]) >= 0 THEN [s[0], i * m + coll.indexOf(baby, s[0])]
       ELSE [(s[0] * inv) % p, -1] END)[1]
RETURN reduce(s = [1, keys[1], loop], i IN range(1, 40) |
  [CASE WHEN s[2] % 2 = 1 THEN (s[0] * s[1]) % p ELSE s[0] END, (s[1] * s[1]) % p, s[2] / 2])[0] AS part1;
