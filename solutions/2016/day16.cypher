// Advent of Code 2016 - Day 16: Dragon Checksum
// https://adventofcode.com/2016/day/16
// No string is built. Repeated "same pair -> 1" over a block of 2^k characters gives 1 iff the block holds an
// even number of 1s, and 2^k is the largest power of two dividing the disk length. The dragon data is
// a 0 b d2 a d3 b ... (a = input, b = its reversed complement, separators = the regular paper-folding
// sequence: separator i, with i = m * 2^k and m odd, is 1 iff m % 4 = 3), so the number of 1s in the first
// n characters has a closed form, and each checksum character is a difference of two such prefix counts.
// @params {disks: [272, 35651584]}
// @example-params {disks: [20, 12]}

CYPHER 25
LET a = [c IN split(trim($data), '') | toInteger(c)]
LET len = size(a)
LET prefA = reduce(p = [0], x IN a | p + [p[-1] + x])
LET onesA = prefA[len]
LET pw = [k IN range(0, 40) | toInteger(2 ^ k)]
LET sums = [disk IN $disks | head([bs IN [reduce(b = 1, _ IN range(1, 40) | CASE WHEN (disk / b) % 2 = 0 THEN b * 2 ELSE b END)] |
  head([pre IN [[j IN range(0, disk / bs) | head([n IN [j * bs] | head([q IN [n / (len + 1)] | head([r IN [n % (len + 1)] |
    ((q + 1) / 2) * onesA + (q / 2) * (len - onesA)
    + reduce(s = 0, p IN pw | s + (q / p + 1) / 4)
    + CASE WHEN q % 2 = 0 THEN prefA[r] ELSE r - (onesA - prefA[len - r]) END])])])]] |
  reduce(s = '', j IN range(0, disk / bs - 1) | s + CASE WHEN (pre[j + 1] - pre[j]) % 2 = 0 THEN '1' ELSE '0' END)])])]

RETURN sums[0] AS part1, sums[1] AS part2;
