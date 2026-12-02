// Advent of Code 2016 - Day 19: An Elephant Named Joseph
// https://adventofcode.com/2016/day/19
// Part 1: Josephus problem with k = 2: with p the largest power of 2 <= n, the winner is 2 (n - p) + 1.
// Part 2 (steal from the Elf across): with p the largest power of 3 <= n, the winner is n when n = p,
// n - p when n <= 2p, else 2n - 3p.

CYPHER 25
LET n = toInteger(trim($data))
LET p2 = reduce(p = 1, _ IN range(1, 40) | CASE WHEN p * 2 <= n THEN p * 2 ELSE p END)
LET p3 = reduce(p = 1, _ IN range(1, 40) | CASE WHEN p * 3 <= n THEN p * 3 ELSE p END)
RETURN 2 * (n - p2) + 1 AS part1,
       CASE WHEN n = p3 THEN n WHEN n <= 2 * p3 THEN n - p3 ELSE 2 * n - 3 * p3 END AS part2;
