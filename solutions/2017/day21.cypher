// Advent of Code 2017 - Day 21: Fractal Art
// https://adventofcode.com/2017/day/21
// @example-params {iters1: 2, iters2: 2}
// @params {iters1: 5, iters2: 18}
// CS: Pattern rewriting with block counts | Graph: none
// Every rule input is expanded to its 8 rotations / flips (parallel key / value lists of row-major strings).
// Sizes go 3 -> 4 -> 6 -> 9, and the nine 3x3 blocks of a 9x9 grid evolve independently from then on, so the
// state is a list of [grid rows, count] that is split into 3x3 blocks (counts merged) whenever it reaches 9x9.

CYPHER 25
LET rules = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [x IN split(trim(l), ' => ') | replace(x, '/', '')]]
LET perms = [k IN [2, 3] | [f IN [0, 1] | [rot IN range(0, 3) |
  [i IN range(0, k * k - 1) | head([rc IN [[i / k, CASE f WHEN 1 THEN k - 1 - i % k ELSE i % k END]] |
    CASE rot WHEN 0 THEN rc[0] * k + rc[1] WHEN 1 THEN (k - 1 - rc[1]) * k + rc[0]
             WHEN 2 THEN (k - 1 - rc[0]) * k + k - 1 - rc[1] ELSE rc[1] * k + k - 1 - rc[0] END])]]]]
LET orients = [r IN rules | head([ch IN [split(r[0], '')] |
  [p IN coll.flatten(perms[CASE size(ch) WHEN 4 THEN 0 ELSE 1 END], 1) |
    [reduce(s = '', i IN p | s + ch[i]), r[1]]]])]
LET keys = [o IN coll.flatten(orients, 1) | o[0]]
LET vals = [o IN coll.flatten(orients, 1) | o[1]]
LET res = [iters IN [$iters1, $iters2] |
  reduce(st = [[['.#.', '..#', '###'], 1]], _ IN range(1, iters) |
    head([nxt IN [[x IN st | [
      head([g IN [x[0]] | head([n IN [size(g)] | head([bs IN [CASE WHEN n % 2 = 0 THEN 2 ELSE 3 END] |
        head([m IN [n / bs] |
        head([outs IN [[bi IN range(0, m - 1) | [bj IN range(0, m - 1) |
            vals[coll.indexOf(keys, reduce(s = '', r IN range(0, bs - 1) | s + substring(g[bi * bs + r], bj * bs, bs)))]]]] |
          [row IN range(0, m * (bs + 1) - 1) |
            reduce(s = '', bj IN range(0, m - 1) |
              s + substring(outs[row / (bs + 1)][bj], (row % (bs + 1)) * (bs + 1), bs + 1))]])])])])]),
      x[1]]]] |
    CASE WHEN size(nxt[0][0]) <> 9 THEN nxt ELSE
      head([blocks IN [coll.flatten([x IN nxt | [b IN range(0, 8) |
          [reduce(s = '', r IN range(0, 2) | s + substring(x[0][(b / 3) * 3 + r], (b % 3) * 3, 3)), x[1]]]], 1)] |
        [k IN coll.distinct([b IN blocks | b[0]]) |
          [[r IN range(0, 2) | substring(k, 3 * r, 3)], reduce(c = 0, b IN blocks | c + CASE WHEN b[0] = k THEN b[1] ELSE 0 END)]]])
    END]))]
LET lit = [st IN res | reduce(t = 0, x IN st | t + x[1] * reduce(c = 0, row IN x[0] | c + size(row) - size(replace(row, '#', ''))))]
LET part1 = lit[0]
LET part2 = lit[1]
RETURN part1, part2;
