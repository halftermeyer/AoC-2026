// Advent of Code 2018 - Day 13: Mine Cart Madness
// https://adventofcode.com/2018/day/13
// CS: discrete simulation in a reduce | Graph: none
// A cart is [pos, dir, turns] with pos = y * 1000 + x (so sorting the positions gives the move order) and
// dir 0 up, 1 right, 2 down, 3 left. Each tick sorts the carts, then an inner reduce moves them one by one:
// '/' maps dir with [1, 0, 3, 2], '\' with [3, 2, 1, 0], '+' turns left / straight / right by turns % 3.
// A cart that moves onto another one removes both (dead carts get pos -1 and are dropped at the end of the tick).
// Part 1: the first crash. Part 2: the last cart left, at the end of that tick.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '']
LET start = coll.flatten([y IN range(0, size(lines) - 1) |
  [x IN range(0, size(lines[y]) - 1) WHERE substring(lines[y], x, 1) IN ['^', '>', 'v', '<'] |
    [y * 1000 + x, coll.indexOf(['^', '>', 'v', '<'], substring(lines[y], x, 1)), 0]]], 1)
LET delta = [-1000, 1, 1000, -1]
// state: [carts, first crash pos or -1, last cart pos or -1 (set when one cart is left), done]
LET res = reduce(s = [start, -1, -1, false], tick IN range(1, 100000) |
  CASE WHEN s[3] THEN s ELSE
    head([cs IN [reduce(t = [[p IN coll.sort([c IN s[0] | c[0]]) | head([c IN s[0] WHERE c[0] = p])], s[1]],
                        i IN range(0, size(s[0]) - 1) |
      CASE WHEN t[0][i][0] = -1 THEN t ELSE
        head([c IN [t[0][i]] |
          head([np IN [c[0] + delta[c[1]]] |
            head([ch IN [substring(lines[np / 1000], np % 1000, 1)] |
              CASE WHEN any(j IN range(0, size(t[0]) - 1) WHERE j <> i AND t[0][j][0] = np)
                // crash: both carts die
                THEN [[j IN range(0, size(t[0]) - 1) |
                        CASE WHEN j = i OR t[0][j][0] = np THEN [-1, 0, 0] ELSE t[0][j] END],
                      CASE WHEN t[1] = -1 THEN np ELSE t[1] END]
                ELSE [[j IN range(0, size(t[0]) - 1) | CASE WHEN j <> i THEN t[0][j] ELSE
                        CASE ch
                          WHEN '/' THEN [np, [1, 0, 3, 2][c[1]], c[2]]
                          WHEN '\\' THEN [np, [3, 2, 1, 0][c[1]], c[2]]
                          WHEN '+' THEN [np, (c[1] + [3, 0, 1][c[2] % 3]) % 4, c[2] + 1]
                          ELSE [np, c[1], c[2]]
                        END END], t[1]]
              END])])])
      END)] |
      head([alive IN [[c IN cs[0] WHERE c[0] <> -1]] |
        [alive, cs[1],
         CASE WHEN size(alive) = 1 THEN alive[0][0] ELSE -1 END,
         size(alive) <= 1]])])
  END)
RETURN (res[1] % 1000) + ',' + (res[1] / 1000) AS part1,
       CASE WHEN res[2] >= 0 THEN (res[2] % 1000) + ',' + (res[2] / 1000) END AS part2;
