// Advent of Code 2019 - Day 18: Many-Worlds Interpretation
// https://adventofcode.com/2019/day/18
// One BFS per key and per robot start on the flat grid (frontier lists, as in 2016 day 24), each frontier cell
// carrying the keys its path needs: doors passed, and keys passed over (going to them first costs nothing more).
// That gives, per (source, key), [distance, needed keys]. Then every move collects exactly one key, so the search
// is a DP by layers (layer k = states with k keys): a state is one integer (mask * 27^R + robot positions in base
// 27, 26 = still at the start) * 16384 + distance; a layer is expanded by a list comprehension, sorted, and
// deduplicated keeping the smallest distance per state. Masks use (mask / 2^k) % 2 (no bitwise operators).
// Part 1 uses the map as is (one '@'), part 2 the map with its centre split into four robots (or as is if it
// already has four '@'): the same code runs on both, a part is null when the map does not fit it.

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET W = size(rows[0])
LET g = split(string.join(rows, ''), '')
LET ats = [i IN range(0, size(g) - 1) WHERE g[i] = '@']
LET s = ats[0]
LET g2 = CASE WHEN size(ats) = 4 THEN g
  WHEN size(ats) = 1 AND all(o IN [-W - 1, -W, -W + 1, -1, 1, W - 1, W, W + 1] WHERE g[s + o] = '.') THEN
    [i IN range(0, size(g) - 1) | CASE WHEN i IN [s - W - 1, s - W + 1, s + W - 1, s + W + 1] THEN '@'
                                       WHEN i IN [s, s - 1, s + 1, s - W, s + W] THEN '#' ELSE g[i] END] END
LET letters = coll.sort(coll.distinct([c IN g WHERE c >= 'a' AND c <= 'z']))
LET K = size(letters)
LET P = [k IN range(0, 25) | toInteger(2 ^ k)]
LET res = [grid IN [CASE WHEN size(ats) = 1 THEN g END, g2] |
  CASE WHEN grid IS NULL THEN null ELSE
  head([starts IN [[i IN range(0, size(grid) - 1) WHERE grid[i] = '@']] |
  head([R IN [size(starts)] |
  // D[src][t] = [distance, needed key indexes] or null; src = key index, or 26 + r for robot r's start
  head([D IN [[src IN range(0, 25 + R) |
    CASE WHEN src < K OR src >= 26 THEN
      head([s0 IN [CASE WHEN src < K THEN coll.indexOf(grid, letters[src]) ELSE starts[src - 26] END] |
      head([found IN [reduce(b = {prev: [], front: [[s0, []]], d: 0, found: []}, _ IN range(1, size(grid)) |
        CASE WHEN size(b.front) = 0 THEN b ELSE
        head([fc IN [[e IN b.front | e[0]]] |
        head([nf IN [[e IN b.front | [e[0], CASE WHEN e[0] <> s0 AND toLower(grid[e[0]]) >= 'a' AND toLower(grid[e[0]]) <= 'z'
                                       THEN e[1] + coll.indexOf(letters, toLower(grid[e[0]])) ELSE e[1] END]]] |
        head([cand IN [coll.flatten([e IN nf | [nb IN [e[0] - 1, e[0] + 1, e[0] - W, e[0] + W]
                         WHERE grid[nb] <> '#' AND NOT nb IN fc AND NOT nb IN b.prev | [nb, e[1]]]], 1)] |
          {prev: fc, d: b.d + 1,
           found: b.found + [e IN b.front WHERE e[0] <> s0 AND grid[e[0]] >= 'a' AND grid[e[0]] <= 'z' |
                               [coll.indexOf(letters, grid[e[0]]), b.d, e[1]]],
           front: [i IN range(0, size(cand) - 1) WHERE NOT cand[i][0] IN [c IN cand[0..i] | c[0]] | cand[i]]}])])]) END).found] |
        [t IN range(0, K - 1) | head([h IN found WHERE h[0] = t | [h[1], h[2]]])]])]) END]] |
  head([B IN [toInteger(27 ^ R)] |
  head([last IN [reduce(layer = [reduce(c = 0, r IN range(0, R - 1) | c + 26 * toInteger(27 ^ r)) * 16384], _ IN range(1, K) |
    head([cand IN [coll.sort(coll.flatten([code IN layer |
      head([st IN [[code / 16384 / B, (code / 16384) % B, code % 16384]] |
        coll.flatten([r IN range(0, R - 1) |
          head([pr IN [(st[1] / toInteger(27 ^ r)) % 27] |
          head([src IN [CASE pr WHEN 26 THEN 26 + r ELSE pr END] |
            [t IN range(0, K - 1) WHERE D[src][t] IS NOT NULL AND (st[0] / P[t]) % 2 = 0
                AND all(x IN D[src][t][1] WHERE (st[0] / P[x]) % 2 = 1) |
              ((st[0] + P[t]) * B + st[1] + (t - pr) * toInteger(27 ^ r)) * 16384 + st[2] + D[src][t][0]]])])], 1)])], 1))] |
      [i IN range(0, size(cand) - 1) WHERE i = 0 OR cand[i] / 16384 <> cand[i - 1] / 16384 | cand[i]]]))] |
  CASE WHEN size(last) > 0 THEN coll.min([c IN last | c % 16384]) END])])])])]) END]
RETURN res[0] AS part1, res[1] AS part2;
