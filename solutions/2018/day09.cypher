// Advent of Code 2018 - Day 9: Marble Mania
// https://adventofcode.com/2018/day/9
// CS: circular deque turned into a self-referencing stream, built by doubling generations | Graph: none
// Keep the circle as a queue D with the current marble last. Marble m: move the front to the back, append m.
// Marble 23k: remove D[L-8]; D becomes D[L-6..] + D[..L-8] + [D[L-7]]. Copying lists per marble is quadratic
// (7M marbles in part 2), so after 4 blocks of 23 marbles played that way, the rest is a FIFO stream F:
// block j (marbles b+1..b+23, b = 23j) reads 16 items Y0..Y15 from F and appends 37 items
//   R0, b+1, b-3, b+2, R1, b+3, b-2, b+4, R2, b+5, b-1, b+6, Y0, b+7, Y1, b+8, ..., Y11, b+18, b+19
// where R0..R2 are Y13..Y15 of block j-1; marble b+23 scores b+23 + Y12. Only the 15 copied items (R, Y0..Y11)
// of each block are stored (list S); every other item of F is a formula of its position. F is read 16 items per
// block but written 37, so S for the next generation of blocks only reads earlier blocks: about 13 generations
// of one list comprehension each reach the 2M items part 2 needs.

CYPHER 25
LET w = split(trim($data), ' ')
LET players = toInteger(w[0])
UNWIND [1, 100] AS factor
LET last = toInteger(w[6]) * factor
LET k0 = 4
// the first k0 blocks (or the whole game if shorter) with the list deque
LET naive = reduce(st = [[0], []], m IN range(1, CASE WHEN last < 23 * k0 THEN last ELSE 23 * k0 END) |
  CASE WHEN m % 23 <> 0 THEN [st[0][1..] + [st[0][0], m], st[1]]
  ELSE head([d IN [st[0]] | head([l IN [size(d)] |
    [d[l - 6..] + d[..l - 8] + [d[l - 7]], st[1] + [[(m - 1) % players, m + d[l - 8]]]]])])
  END)
LET fi = naive[0][6..]
LET nf = size(fi)
LET r0 = [naive[0][0], naive[0][2], naive[0][4]]
LET jmax = (last - 23) / 23
LET need = CASE WHEN jmax >= k0 THEN (16 * (jmax - k0) + 12 - nf) / 37 + 1 ELSE 0 END
// generation boundaries: blocks [n, n2) only read F positions of blocks < n
LET gens = reduce(g = [0], i IN range(1, 60) |
  CASE WHEN g[-1] >= need THEN g ELSE g + [CASE WHEN (nf + 37 * g[-1] - 16) / 16 + 1 < need
                                              THEN (nf + 37 * g[-1] - 16) / 16 + 1 ELSE need END] END)
LET s = reduce(s = [], gi IN range(0, size(gens) - 2) |
  s + [t IN range(15 * gens[gi], 15 * gens[gi + 1] - 1) |
    head([jj IN [t / 15] | head([i IN [t % 15] |
      CASE WHEN i < 3 AND jj = 0 THEN r0[i] ELSE
        head([p IN [CASE WHEN i < 3 THEN 16 * (jj - 1) + 13 + i ELSE 16 * jj + i - 3 END] |
          CASE WHEN p < nf THEN fi[p] ELSE
            head([q IN [p - nf] | head([o IN [q % 37] | head([b IN [23 * (k0 + q / 37)] |
              CASE
                WHEN o < 12 AND o % 4 = 0 THEN s[15 * (q / 37) + o / 4]
                WHEN o < 12 AND o % 2 = 0 THEN b - 3 + o / 4
                WHEN o < 12 THEN b + (o + 1) / 2
                WHEN o < 36 AND o % 2 = 0 THEN s[15 * (q / 37) + 3 + (o - 12) / 2]
                WHEN o < 36 THEN b + 7 + (o - 13) / 2
                ELSE b + 19
              END])])])
          END])
      END])])])
// [player, points] of every marble 23j+23 after the naive part
LET scores = naive[1] + [jj IN range(0, jmax - k0) |
  head([p IN [16 * jj + 12] |
    [(23 * (k0 + jj) + 22) % players, 23 * (k0 + jj) + 23 +
      CASE WHEN p < nf THEN fi[p] ELSE
        head([q IN [p - nf] | head([o IN [q % 37] | head([b IN [23 * (k0 + q / 37)] |
          CASE
            WHEN o < 12 AND o % 4 = 0 THEN s[15 * (q / 37) + o / 4]
            WHEN o < 12 AND o % 2 = 0 THEN b - 3 + o / 4
            WHEN o < 12 THEN b + (o + 1) / 2
            WHEN o < 36 AND o % 2 = 0 THEN s[15 * (q / 37) + 3 + (o - 12) / 2]
            WHEN o < 36 THEN b + 7 + (o - 13) / 2
            ELSE b + 19
          END])])])
      END]])]
WITH factor, scores
UNWIND scores AS sc
WITH factor, sc[0] AS player, sum(sc[1]) AS total
WITH factor, max(total) AS best ORDER BY factor
WITH collect(best) AS b
RETURN b[0] AS part1, b[1] AS part2;
