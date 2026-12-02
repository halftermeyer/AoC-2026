// Advent of Code 2018 - Day 15: Beverage Bandits
// https://adventofcode.com/2018/day/15
// CS: turn-based simulation with a BFS per move, all in nested reduces | Graph: none (the cave is a string)
// The map is one string g (cell p = y * w + x), units are [pos, 'E' | 'G', hp]. A unit not next to an enemy runs a
// level-by-level BFS that carries, for each reached cell, the first step of its shortest paths that comes first in
// reading order (cells of a level are keyed q * 10000 + first step and sorted, the first key per cell wins). The
// first level that holds a cell next to an enemy stops the BFS: its first cell in reading order gives the step.
// Visited cells are marked in a copy of the map string (strings are cheap to carry; substring is O(offset), fine for
// ~1000 cells). Attack: the adjacent enemy with the fewest hit points, then reading order.
// Part 1: elf power 3. Part 2: powers 4, 5, ... with the fight stopped as soon as an elf dies.

CYPHER 25
LET lines = [l IN split(trim($data), '\n') WHERE trim(l) <> '' | trim(l)]
LET w = size(lines[0])
LET g0 = reduce(s = '', l IN lines | s + l)
LET n = size(g0)
LET adj = [p IN range(0, n - 1) | CASE WHEN substring(g0, p, 1) = '#' THEN [] ELSE
  [q IN [p - w, p - 1, p + 1, p + w] WHERE substring(g0, q, 1) <> '#'] END]
LET units0 = [p IN range(0, n - 1) WHERE substring(g0, p, 1) IN ['E', 'G'] | [p, substring(g0, p, 1), 200]]
// search state: [part 1, part 2 or -1]
LET search = reduce(sr = [-1, -1], power IN range(3, 200) |
  CASE WHEN sr[1] >= 0 THEN sr ELSE
    head([fight IN [reduce(c = [g0, units0, 0, 0], round IN range(0, 1000) |
      // c: [map, units, status (0 running, 1 over, 2 an elf died in part 2), completed rounds]
      CASE WHEN c[2] <> 0 THEN c ELSE
        head([t IN [reduce(st = [c[0], c[1], 0],
                           i IN [pp IN coll.sort([u IN c[1] WHERE u[2] > 0 | u[0]]) |
                                 head([j IN range(0, size(c[1]) - 1) WHERE c[1][j][0] = pp AND c[1][j][2] > 0])] |
          CASE WHEN st[2] <> 0 OR st[1][i][2] <= 0 THEN st ELSE
            head([u IN [st[1][i]] | head([foe IN [CASE u[1] WHEN 'E' THEN 'G' ELSE 'E' END] |
              CASE WHEN none(v IN st[1] WHERE v[2] > 0 AND v[1] = foe) THEN [st[0], st[1], 1] ELSE
                head([np IN [CASE WHEN any(q IN adj[u[0]] WHERE substring(st[0], q, 1) = foe) THEN u[0] ELSE
                  // BFS: [frontier of [cell, first step], visited map, chosen first step or -1, done]
                  reduce(b = [[q IN adj[u[0]] WHERE substring(st[0], q, 1) = '.' | [q, q]],
                              reduce(s = st[0], q IN adj[u[0]] | CASE WHEN substring(s, q, 1) = '.'
                                     THEN left(s, q) + 'v' + substring(s, q + 1) ELSE s END),
                              -1, false], lvl IN range(1, n) |
                    CASE WHEN b[3] THEN b
                      WHEN size(b[0]) = 0 THEN [[], b[1], -1, true] ELSE
                      head([hits IN [[f IN b[0] WHERE any(m IN adj[f[0]] WHERE substring(st[0], m, 1) = foe)]] |
                        CASE WHEN size(hits) > 0
                          THEN [[], b[1], head([h IN hits WHERE h[0] = coll.min([x IN hits | x[0]])])[1], true]
                          ELSE head([keys IN [coll.sort(coll.flatten([f IN b[0] |
                                     [q IN adj[f[0]] WHERE substring(b[1], q, 1) = '.' | q * 10000 + f[1]]], 1))] |
                            head([nf IN [[k IN range(0, size(keys) - 1)
                                          WHERE k = 0 OR keys[k] / 10000 <> keys[k - 1] / 10000 |
                                          [keys[k] / 10000, keys[k] % 10000]]] |
                              [nf, reduce(s = b[1], f IN nf | left(s, f[0]) + 'v' + substring(s, f[0] + 1)), -1, false]])])
                        END])
                    END)[2] END] |
                  head([pos IN [CASE WHEN np < 0 THEN u[0] ELSE np END] |
                    head([gm IN [CASE WHEN pos = u[0] THEN st[0] ELSE
                                  head([s1 IN [left(st[0], u[0]) + '.' + substring(st[0], u[0] + 1)] |
                                    left(s1, pos) + u[1] + substring(s1, pos + 1)]) END] |
                      head([us IN [[j IN range(0, size(st[1]) - 1) |
                                    CASE WHEN j = i THEN [pos, u[1], u[2]] ELSE st[1][j] END]] |
                        head([tk IN [coll.min([v IN us WHERE v[2] > 0 AND v[1] = foe AND v[0] IN adj[pos] |
                                               v[2] * 10000 + v[0]])] |
                          CASE WHEN tk IS NULL THEN [gm, us, 0] ELSE
                            head([tp IN [tk % 10000] | head([hit IN [CASE u[1] WHEN 'E' THEN power ELSE 3 END] |
                              head([dead IN [tk / 10000 <= hit] |
                                [CASE WHEN dead THEN left(gm, tp) + '.' + substring(gm, tp + 1) ELSE gm END,
                                 [v IN us | CASE WHEN v[0] = tp AND v[2] > 0 THEN [v[0], v[1], v[2] - hit] ELSE v END],
                                 CASE WHEN dead AND foe = 'E' AND power > 3 THEN 2 ELSE 0 END]])])])
                          END])])])])])
              END])])
          END)] |
          [t[0], t[1], t[2], CASE WHEN t[2] = 0 THEN c[3] + 1 ELSE c[3] END]])
      END)] |
      head([outcome IN [fight[3] * reduce(s = 0, v IN fight[1] | s + CASE WHEN v[2] > 0 THEN v[2] ELSE 0 END)] |
        CASE WHEN power = 3 THEN [outcome, -1]
             WHEN fight[2] = 1 THEN [sr[0], outcome]
             ELSE sr END])])
  END)
RETURN search[0] AS part1, search[1] AS part2;
