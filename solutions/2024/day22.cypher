// Advent of Code 2024 - Day 22: Monkey Market
// https://adventofcode.com/2024/day/22
// $data = puzzle input. Statements end with ';' at end of line.
// No graph, no bitwise operators. One secret step is linear over GF(2) on 24 bits, so M^k(s) is the XOR of
// the images of s's three bytes. XOR without bitwise operators: write each bit as a base-4 digit ("spread"
// form); adding up to three spread values never carries, and a 65,536-entry table P turns 8 base-4 digits back
// into the byte of their parities. A[k][j * 256 + b] = spread(M^k(b << 8j)), for k = 0..50: A[1] is computed
// with a bit-by-bit XOR, A[k] from A[k - 1] through A[1]. A buyer's secrets: jump by M^50 to s_0, s_50, ...,
// s_2000, then M^k (k < 50) from each jump point: no sequential reduce over 2,000 steps, no long appends.
// Part 2: each 4-change sequence is one integer (base 19); per buyer, sort key * 4096 + index and keep the
// first index of each key; then sum the prices per key over all buyers (integer grouping keys, no maps).

// part 1
CYPHER 25
LET buyers = [l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(l))]
LET P2 = reduce(p = [1], i IN range(1, 24) | p + [p[-1] * 2])
LET P4 = reduce(p = [1], i IN range(1, 24) | p + [p[-1] * 4])
LET SP = [b IN range(0, 255) | reduce(v = 0, i IN range(0, 7) | v + ((b / P2[i]) % 2) * P4[i])]
LET P = [c IN range(0, 65535) | reduce(v = 0, i IN range(0, 7) | v + ((c / P4[i]) % 2) * P2[i])]
LET A1 = [e IN range(0, 767) | head([x IN [(e % 256) * P2[8 * (e / 256)]] |
  head([s1 IN [reduce(v = 0, i IN range(0, 23) | v + CASE WHEN (x / P2[i]) % 2 <> ((x * 64) % 16777216 / P2[i]) % 2 THEN P2[i] ELSE 0 END)] |
  head([s2 IN [reduce(v = 0, i IN range(0, 23) | v + CASE WHEN (s1 / P2[i]) % 2 <> ((s1 / 32) / P2[i]) % 2 THEN P2[i] ELSE 0 END)] |
  head([s3 IN [reduce(v = 0, i IN range(0, 23) | v + CASE WHEN (s2 / P2[i]) % 2 <> ((s2 * 2048) % 16777216 / P2[i]) % 2 THEN P2[i] ELSE 0 END)] |
    SP[s3 % 256] + SP[(s3 / 256) % 256] * P4[8] + SP[s3 / 65536] * P4[16]])])])])]
LET A50 = reduce(Ak = [e IN range(0, 767) | SP[e % 256] * P4[8 * (e / 256)]], k IN range(1, 50) | [e IN Ak |
  head([x IN [P[e % 65536] + 256 * P[(e / 65536) % 65536] + 65536 * P[e / 4294967296]] |
  head([y IN [A1[x % 256] + A1[256 + (x / 256) % 256] + A1[512 + x / 65536]] |
  head([z IN [P[y % 65536] + 256 * P[(y / 65536) % 65536] + 65536 * P[y / 4294967296]] |
    SP[z % 256] + SP[(z / 256) % 256] * P4[8] + SP[z / 65536] * P4[16]])])])])
RETURN reduce(tot = 0, s0 IN buyers | tot + reduce(s = s0, m IN range(1, 40) |
  head([y IN [A50[s % 256] + A50[256 + (s / 256) % 256] + A50[512 + s / 65536]] |
    P[y % 65536] + 256 * P[(y / 65536) % 65536] + 65536 * P[y / 4294967296]]))) AS part1;

// part 2: the tables go in one node (a list carried through the 1,734 buyer rows would be copied per row and
// hit the 256 MB single-value limit); each buyer runs in its own CALL and reads them from the node.
CYPHER 25
LET P2 = reduce(p = [1], i IN range(1, 24) | p + [p[-1] * 2])
LET P4 = reduce(p = [1], i IN range(1, 24) | p + [p[-1] * 4])
LET SP = [b IN range(0, 255) | reduce(v = 0, i IN range(0, 7) | v + ((b / P2[i]) % 2) * P4[i])]
LET P = [c IN range(0, 65535) | reduce(v = 0, i IN range(0, 7) | v + ((c / P4[i]) % 2) * P2[i])]
LET A1 = [e IN range(0, 767) | head([x IN [(e % 256) * P2[8 * (e / 256)]] |
  head([s1 IN [reduce(v = 0, i IN range(0, 23) | v + CASE WHEN (x / P2[i]) % 2 <> ((x * 64) % 16777216 / P2[i]) % 2 THEN P2[i] ELSE 0 END)] |
  head([s2 IN [reduce(v = 0, i IN range(0, 23) | v + CASE WHEN (s1 / P2[i]) % 2 <> ((s1 / 32) / P2[i]) % 2 THEN P2[i] ELSE 0 END)] |
  head([s3 IN [reduce(v = 0, i IN range(0, 23) | v + CASE WHEN (s2 / P2[i]) % 2 <> ((s2 * 2048) % 16777216 / P2[i]) % 2 THEN P2[i] ELSE 0 END)] |
    SP[s3 % 256] + SP[(s3 / 256) % 256] * P4[8] + SP[s3 / 65536] * P4[16]])])])])]
LET A = reduce(A = [[e IN range(0, 767) | SP[e % 256] * P4[8 * (e / 256)]]], k IN range(1, 50) | A + [[e IN A[-1] |
  head([x IN [P[e % 65536] + 256 * P[(e / 65536) % 65536] + 65536 * P[e / 4294967296]] |
  head([y IN [A1[x % 256] + A1[256 + (x / 256) % 256] + A1[512 + x / 65536]] |
  head([z IN [P[y % 65536] + 256 * P[(y / 65536) % 65536] + 65536 * P[y / 4294967296]] |
    SP[z % 256] + SP[(z / 256) % 256] * P4[8] + SP[z / 65536] * P4[16]])])])]])
CREATE (:Tables {P: P, A: coll.flatten(A)});

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(l))] AS s0
CALL (s0) {
  MATCH (t:Tables)
  LET P = t.P
  LET A = t.A
  LET bases = reduce(bs = [s0], m IN range(1, 40) | bs + [
    head([y IN [A[38400 + bs[-1] % 256] + A[38656 + (bs[-1] / 256) % 256] + A[38912 + bs[-1] / 65536]] |
      P[y % 65536] + 256 * P[(y / 65536) % 65536] + 65536 * P[y / 4294967296]])])
  LET prices = coll.flatten([b IN bases | [k IN range(0, 49) |
    head([y IN [A[k * 768 + b % 256] + A[k * 768 + 256 + (b / 256) % 256] + A[k * 768 + 512 + b / 65536]] |
      (P[y % 65536] + 256 * P[(y / 65536) % 65536] + 65536 * P[y / 4294967296]) % 10])]])[..2001]
  LET d = [i IN range(1, 2000) | prices[i] - prices[i - 1] + 9]
  LET enc = coll.sort([i IN range(4, 2000) | (((d[i - 4] * 19 + d[i - 3]) * 19 + d[i - 2]) * 19 + d[i - 1]) * 4096 + i])
  RETURN [j IN range(0, size(enc) - 1) WHERE j = 0 OR enc[j] / 4096 <> enc[j - 1] / 4096 |
    (enc[j] / 4096) * 16 + prices[enc[j] % 4096]] AS firsts
}
UNWIND firsts AS f
WITH f / 16 AS key, sum(f % 16) AS total
RETURN max(total) AS part2;
