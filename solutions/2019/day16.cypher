// Advent of Code 2019 - Day 16: Flawed Frequency Transmission
// https://adventofcode.com/2019/day/16
// Part 1: 100 phases on the digit list. A phase uses prefix sums P (P[k] = sum of the first k digits, built from
// blocks of 26 so it stays linear): output m (1-based) = |sum over t of (P[m(4t+2)-1] - P[m(4t+1)-1])
// - (P[m(4t+4)-1] - P[m(4t+3)-1])| mod 10, indexes clamped to n.
// Part 2: the offset lies in the second half of the 10000x signal, where a phase is a suffix sum; after 100 phases
// digit k of the tail is sum over j of C(j + 99, 99) * x[k + j] mod 10. C(j + 99, 99) mod 10 comes from Lucas'
// theorem mod 2 (99 = 1100011b: bits 0, 1, 5, 6 of j + 99 must be set) and mod 5 (99 = 344 in base 5), joined by
// CRT (c = 5 c2 + 6 c5 mod 10); only the ~8% non-zero coefficients are kept. part2 = null if the offset is not
// in the second half (e.g. the part 1 example).

CYPHER 25
LET x0 = [d IN split(trim($data), '') | toInteger(d)]
LET n = size(x0)
LET out = reduce(x = x0, _ IN range(1, 100) |
  head([bp IN [[b IN range(0, n / 26 + 1) | reduce(a = 0, v IN x[0..b * 26] | a + v)]] |
  head([P IN [[0] + [k IN range(0, n - 1) | bp[k / 26] + reduce(a = 0, v IN x[(k / 26) * 26..k + 1] | a + v)]] |
    [m IN range(1, n) | abs(reduce(a = 0, t IN range(0, n / (4 * m) + 1) |
      a + P[coll.min([n, m * (4 * t + 2) - 1])] - P[coll.min([n, m * (4 * t + 1) - 1])]
        - P[coll.min([n, m * (4 * t + 4) - 1])] + P[coll.min([n, m * (4 * t + 3) - 1])])) % 10]])]))
LET part1 = string.join([d IN out[0..8] | toString(d)], '')
LET off = toInteger(substring(trim($data), 0, 7))
LET L = 10000 * n - off
LET coef = CASE WHEN off >= 5000 * n AND L >= 8 THEN
  [j IN range(0, L - 1) WHERE
     ((j + 99) % 2 = 1 AND ((j + 99) / 2) % 2 = 1 AND ((j + 99) / 32) % 2 = 1 AND ((j + 99) / 64) % 2 = 1)
     OR ((j + 99) % 5 = 4 AND ((j + 99) / 5) % 5 = 4 AND ((j + 99) / 25) % 5 >= 3) |
   [j, (5 * CASE WHEN (j + 99) % 2 = 1 AND ((j + 99) / 2) % 2 = 1 AND ((j + 99) / 32) % 2 = 1
                      AND ((j + 99) / 64) % 2 = 1 THEN 1 ELSE 0 END
        + 6 * CASE WHEN (j + 99) % 5 = 4 AND ((j + 99) / 5) % 5 = 4 THEN
                CASE ((j + 99) / 25) % 5 WHEN 3 THEN 1 WHEN 4 THEN 4 ELSE 0 END ELSE 0 END) % 10]] END
LET part2 = CASE WHEN coef IS NOT NULL THEN string.join([k IN range(0, 7) |
  toString(reduce(a = 0, jc IN coef | CASE WHEN jc[0] <= L - 1 - k THEN a + jc[1] * x0[(off + k + jc[0]) % n] ELSE a END) % 10)], '') END
RETURN part1, part2;
