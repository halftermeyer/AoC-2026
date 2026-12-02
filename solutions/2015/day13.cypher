// Advent of Code 2015 - Day 13: Knights of the Dinner Table
// https://adventofcode.com/2015/day/13
// w[i][j] = happiness gained by i next to j plus j next to i. Seat 0 is fixed and every order of the others is
// tried (7! = 5040 tables for 8 guests). Part 2: "me" sits between two guests with 0 either way, which removes
// one edge of the table, so the best table with me is max over tables of (total - weakest edge).

CYPHER 25
LET facts = [l IN split($data, '\n') WHERE trim(l) <> '' |
  head([w IN [split(replace(trim(l), '.', ''), ' ')] |
    {a: w[0], b: w[10], h: toInteger(w[3]) * CASE w[2] WHEN 'lose' THEN -1 ELSE 1 END}])]
LET names = coll.sort(coll.distinct([f IN facts | f.a]))
LET n = size(names)
LET h = [a IN names | [b IN names | coalesce(head([f IN facts WHERE f.a = a AND f.b = b | f.h]), 0)]]
LET w = [i IN range(0, n - 1) | [j IN range(0, n - 1) | h[i][j] + h[j][i]]]
LET perms = reduce(acc = [[0]], k IN range(1, n - 1) |
  coll.flatten([p IN acc | [x IN range(1, n - 1) WHERE NOT x IN p | p + x]]))
UNWIND perms AS p
LET edges = [i IN range(0, n - 1) | w[p[i]][p[(i + 1) % n]]]
LET total = reduce(t = 0, e IN edges | t + e)
RETURN max(total) AS part1, max(total - coll.min(edges)) AS part2;
