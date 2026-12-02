// Advent of Code 2019 - Day 22: Slam Shuffle
// https://adventofcode.com/2019/day/22
// @example-params {size: 10, card: 0, size2: 10007, times: 7, pos: 1234}
// @params {size: 10007, card: 2019, size2: 119315717514047, times: 101741582076661, pos: 2020}
// Every technique maps a position p linearly mod the deck size: new stack -p - 1, cut n p - n, increment k k p.
// The shuffle is their composition f(p) = a p + b. Part 1 = f($card) mod $size. Part 2 (prime deck size m < 2^47):
// f^N(p) = A p + B with A = a^N, B = b (A - 1) / (a - 1); the card at $pos is f^-N($pos) = ($pos - B) / A, inverses
// by Fermat (x^(m-2)), powers by square-and-multiply on e % 2 and e / 2 (no bitwise operators). Products of two
// numbers < m overflow 64 bits, so x * y mod m is done by Horner on the three 16-bit chunks of y (each partial
// product stays < 2^63). The example's part 2 uses a 10007-card deck shuffled 7 times (checked by brute force).

CYPHER 25
LET ops = [l IN split($data, '\n') WHERE trim(l) <> '' |
  CASE WHEN trim(l) = 'deal into new stack' THEN [-1, -1]
       WHEN trim(l) STARTS WITH 'cut' THEN [1, -toInteger(split(trim(l), ' ')[1])]
       ELSE [toInteger(split(trim(l), ' ')[3]), 0] END]
LET m1 = $size
LET f1 = reduce(f = [1, 0], o IN ops | [(o[0] * f[0]) % m1, (o[0] * f[1] + o[1]) % m1])
LET part1 = ((f1[0] * $card + f1[1]) % m1 + m1) % m1
LET m = $size2
// composition with x * y mod m by 16-bit chunks of y (x, y in [0, m))
LET f = reduce(f = [1, 0], o IN ops |
  head([c IN [(o[0] % m + m) % m] | [
    reduce(r = 0, ch IN [(f[0] / 4294967296) % 65536, (f[0] / 65536) % 65536, f[0] % 65536] | ((r * 65536) % m + (c * ch) % m) % m),
    (reduce(r = 0, ch IN [(f[1] / 4294967296) % 65536, (f[1] / 65536) % 65536, f[1] % 65536] | ((r * 65536) % m + (c * ch) % m) % m)
      + (o[1] % m + m) % m) % m]]))
// [a^N, (a - 1)^(m - 2)] by square-and-multiply
LET pw = [be IN [[f[0], $times], [(f[0] - 1 + m) % m, m - 2]] |
  reduce(s = [1, be[0], be[1]], _ IN range(1, 64) | CASE WHEN s[2] = 0 THEN s ELSE [
    CASE WHEN s[2] % 2 = 1 THEN reduce(r = 0, ch IN [(s[1] / 4294967296) % 65536, (s[1] / 65536) % 65536, s[1] % 65536] |
      ((r * 65536) % m + (s[0] * ch) % m) % m) ELSE s[0] END,
    reduce(r = 0, ch IN [(s[1] / 4294967296) % 65536, (s[1] / 65536) % 65536, s[1] % 65536] | ((r * 65536) % m + (s[1] * ch) % m) % m),
    s[2] / 2] END)[0]]
LET A = pw[0]
// B = b * (A - 1) * inv(a - 1)
LET B = reduce(r = f[1], y IN [(A - 1 + m) % m, pw[1]] |
  reduce(t = 0, ch IN [(y / 4294967296) % 65536, (y / 65536) % 65536, y % 65536] | ((t * 65536) % m + (r * ch) % m) % m))
LET invA = reduce(s = [1, A, m - 2], _ IN range(1, 64) | CASE WHEN s[2] = 0 THEN s ELSE [
    CASE WHEN s[2] % 2 = 1 THEN reduce(r = 0, ch IN [(s[1] / 4294967296) % 65536, (s[1] / 65536) % 65536, s[1] % 65536] |
      ((r * 65536) % m + (s[0] * ch) % m) % m) ELSE s[0] END,
    reduce(r = 0, ch IN [(s[1] / 4294967296) % 65536, (s[1] / 65536) % 65536, s[1] % 65536] | ((r * 65536) % m + (s[1] * ch) % m) % m),
    s[2] / 2] END)[0]
LET d = (($pos - B) % m + m) % m
LET part2 = reduce(r = 0, ch IN [(invA / 4294967296) % 65536, (invA / 65536) % 65536, invA % 65536] | ((r * 65536) % m + (d * ch) % m) % m)
RETURN part1, part2;
