// Advent of Code 2016 - Day 21: Scrambled Letters and Hash
// https://adventofcode.com/2016/day/21
// The password is a list of letters folded by reduce over the operations; each operation is one list
// comprehension over the positions. Part 2 runs the inverse operations in reverse order: swaps and reverse are
// their own inverse, rotate left/right swap, move X to Y becomes move Y to X, and "rotate based on letter X"
// becomes "unrotate": the left rotation j whose result, rotated forward by its own rule, gives back the input.
// @example-params {pw: 'abcde', scrambled: 'decab'}
// @params {pw: 'abcdefgh', scrambled: 'fbgdceah'}

CYPHER 25
LET ops = [l IN split($data, '\n') WHERE l <> '' | split(l, ' ')]
LET inverse = reverse([w IN ops |
  CASE
    WHEN w[0] = 'rotate' AND w[1] = 'left' THEN ['rotate', 'right', w[2]]
    WHEN w[0] = 'rotate' AND w[1] = 'right' THEN ['rotate', 'left', w[2]]
    WHEN w[0] = 'rotate' THEN ['unrotate', w[6]]
    WHEN w[0] = 'move' THEN ['move', 'position', w[5], 'to', 'position', w[2]]
    ELSE w END])
LET res = [job IN [{pw: $pw, ops: ops}, {pw: $scrambled, ops: inverse}] |
  head([n IN [size(job.pw)] | string.join(reduce(p = split(job.pw, ''), w IN job.ops |
  CASE
    WHEN w[0] = 'swap' AND w[1] = 'position' THEN
      head([xy IN [[toInteger(w[2]), toInteger(w[5])]] |
        [i IN range(0, n - 1) | CASE i WHEN xy[0] THEN p[xy[1]] WHEN xy[1] THEN p[xy[0]] ELSE p[i] END]])
    WHEN w[0] = 'swap' THEN [c IN p | CASE c WHEN w[2] THEN w[5] WHEN w[5] THEN w[2] ELSE c END]
    WHEN w[0] = 'rotate' AND w[1] = 'left' THEN
      head([k IN [toInteger(w[2]) % n] | [i IN range(0, n - 1) | p[(i + k) % n]]])
    WHEN w[0] = 'rotate' AND w[1] = 'right' THEN
      head([k IN [toInteger(w[2]) % n] | [i IN range(0, n - 1) | p[(i - k + n) % n]]])
    WHEN w[0] = 'rotate' THEN
      head([x IN [coll.indexOf(p, w[6])] | head([k IN [(1 + x + CASE WHEN x >= 4 THEN 1 ELSE 0 END) % n] |
        [i IN range(0, n - 1) | p[(i - k + n) % n]]])])
    WHEN w[0] = 'unrotate' THEN
      head([j IN range(0, n - 1) WHERE
          head([x IN [(coll.indexOf(p, w[1]) - j + n) % n] | (1 + x + CASE WHEN x >= 4 THEN 1 ELSE 0 END) % n]) = j |
        [i IN range(0, n - 1) | p[(i + j) % n]]])
    WHEN w[0] = 'reverse' THEN
      head([xy IN [[toInteger(w[2]), toInteger(w[4])]] |
        [i IN range(0, n - 1) | CASE WHEN xy[0] <= i <= xy[1] THEN p[xy[0] + xy[1] - i] ELSE p[i] END]])
    WHEN w[0] = 'move' THEN
      head([xy IN [[toInteger(w[2]), toInteger(w[5])]] | head([q IN [p[0..xy[0]] + p[xy[0] + 1..]] |
        q[0..xy[1]] + [p[xy[0]]] + q[xy[1]..]])])
  END), '')])]
RETURN res[0] AS part1, res[1] AS part2;
