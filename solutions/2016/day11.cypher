// Advent of Code 2016 - Day 11: Radioisotope Thermoelectric Generators
// https://adventofcode.com/2016/day/11
// BFS over states. A state is canonical: the elements are interchangeable, so only the sorted multiset of
// (generator floor, chip floor) pairs matters; it is packed in one integer (base 16 per pair, times 4, + elevator).
// Moves are reversible, so each BFS layer only has to be deduplicated against the two previous layers
// (coll.distinct over prev + cur + next, keeping the tail). Part 2 adds two pairs on the first floor
// (-1 = goal unreachable: the case for part 2 on the example).

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE size(l) > 0]
LET words = [f IN range(0, size(lines) - 1) |
  split(replace(replace(replace(lines[f], ',', ''), '.', ''), '-compatible', ''), ' ')]
LET gens = coll.flatten([f IN range(0, size(words) - 1) |
  [i IN range(1, size(words[f]) - 1) WHERE words[f][i] = 'generator' | [words[f][i - 1], f]]])
LET chips = coll.flatten([f IN range(0, size(words) - 1) |
  [i IN range(1, size(words[f]) - 1) WHERE words[f][i] = 'microchip' | [words[f][i - 1], f]]])
LET pairs = [g IN gens | g[1] * 4 + head([c IN chips WHERE c[0] = g[0] | c[1]])]

LET answers = [start IN [pairs, pairs + [0, 0]] | head([n IN [size(start)] |
  head([pw IN [[k IN range(0, n - 1) | toInteger(16 ^ k)]] |
  head([goal IN [reduce(a = 0, _ IN range(1, n) | a * 16 + 15) * 4 + 3] |
  reduce(st = [[], [reduce(a = 0, p IN coll.sort(start) | a * 16 + p) * 4], 0, -1], _ IN range(1, 500) |
    CASE WHEN st[3] >= 0 OR size(st[1]) = 0 THEN st
    WHEN goal IN st[1] THEN [[], [], st[2], st[2]]
    ELSE head([nx IN [coll.flatten([s IN st[1] |
      head([e IN [s % 4] | head([it IN [coll.flatten([k IN range(0, n - 1) | [(s / 4 / pw[k]) % 16 / 4, (s / 4 / pw[k]) % 4]])] |
      head([on IN [[i IN range(0, 2 * n - 1) WHERE it[i] = e]] |
        [mv IN coll.flatten([d IN [1, -1] WHERE e + d >= 0 AND e + d <= 3 AND (d = 1 OR any(x IN it WHERE x < e)) |
            [set IN [a IN on | [a]] + coll.flatten([a IN on | [b IN on WHERE b > a | [a, b]]]) |
              [e + d, [k IN range(0, 2 * n - 1) | CASE WHEN k IN set THEN e + d ELSE it[k] END]]]])
          WHERE none(k IN range(0, n - 1) WHERE mv[1][2 * k + 1] <> mv[1][2 * k]
            AND any(j IN range(0, n - 1) WHERE mv[1][2 * j] = mv[1][2 * k + 1]))
          | reduce(a = 0, p IN coll.sort([k IN range(0, n - 1) | mv[1][2 * k] * 4 + mv[1][2 * k + 1]]) | a * 16 + p) * 4 + mv[0]]
      ])])])])] |
      [st[1], coll.distinct(st[0] + st[1] + nx)[size(st[0]) + size(st[1])..], st[2] + 1, -1]])
    END)[3]])])])]

RETURN answers[0] AS part1, answers[1] AS part2;
