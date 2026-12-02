// Advent of Code 2024 - Day 9: Disk Fragmenter
// https://adventofcode.com/2024/day/9
// $data = puzzle input. Statements end with ';' at end of line.
// No graph. Part 1 works on blocks: N file blocks end up in positions 0..N-1; the j-th free block below N gets the
// j-th file block counted from the end. Part 2 moves whole files (highest id first) in a reduce over the files.
// Each gap is one integer pos * 10 + size (size <= 9) in a list G, with the largest gap size per block of 100 gaps
// in BM: the leftmost fitting gap is found by scanning BM (100 values) then one block (100 values), not all gaps.

// part 1
CYPHER 25
LET d = [c IN split(trim($data), '') | toInteger(c)]
LET layout = coll.flatten([k IN range(0, size(d) - 1) WHERE d[k] > 0 |
  [b IN range(1, d[k]) | CASE WHEN k % 2 = 0 THEN k / 2 ELSE -1 END]])
LET F = [x IN layout WHERE x >= 0]
LET N = size(F)
LET free = [p IN range(0, N - 1) WHERE layout[p] < 0]
RETURN reduce(t = 0, p IN range(0, N - 1) | t + CASE WHEN layout[p] >= 0 THEN p * layout[p] ELSE 0 END) +
       reduce(t = 0, j IN range(0, size(free) - 1) | t + free[j] * F[N - 1 - j]) AS part1;

// part 2
CYPHER 25
LET d = [c IN split(trim($data), '') | toInteger(c)] + [0]
LET n = size(d) / 2
LET start = reduce(acc = [0], x IN d | acc + [acc[-1] + x])
LET fl = [i IN range(0, n - 1) | d[2 * i]]
LET fp = [i IN range(0, n - 1) | start[2 * i]]
LET G0 = [i IN range(0, n - 1) | start[2 * i + 1] * 10 + d[2 * i + 1]]
LET NB = (n + 99) / 100
LET BM0 = [b IN range(0, NB - 1) | coll.max([j IN range(b * 100, coll.min([b * 100 + 99, n - 1])) | G0[j] % 10])]
// s = [G, BM, checksum]
LET fin = reduce(s = [G0, BM0, 0], i IN range(n - 1, 0, -1) |
  head([L IN [fl[i]] |
  head([b IN [head([b IN range(0, NB - 1) WHERE s[1][b] >= L])] |
  head([j IN [CASE WHEN b IS NULL THEN null ELSE
                head([j IN range(b * 100, coll.min([b * 100 + 99, n - 1])) WHERE s[0][j] % 10 >= L]) END] |
    CASE WHEN j IS NOT NULL AND j < i THEN
      head([G IN [s[0][..j] + [s[0][j] + L * 9] + s[0][j + 1..]] |
        [G, s[1][..b] + [coll.max([k IN range(b * 100, coll.min([b * 100 + 99, n - 1])) | G[k] % 10])] + s[1][b + 1..],
         s[2] + i * (L * (s[0][j] / 10) + L * (L - 1) / 2)]])
    ELSE [s[0], s[1], s[2] + i * (L * fp[i] + L * (L - 1) / 2)] END])])]))
RETURN fin[2] AS part2;
