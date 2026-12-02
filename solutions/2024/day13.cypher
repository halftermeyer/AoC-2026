// Advent of Code 2024 - Day 13: Claw Contraption
// https://adventofcode.com/2024/day/13
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: each machine is a 2x2 linear system a * A + b * B = P, solved with Cramer's rule. A machine counts
// when both presses are whole (remainders 0) and not negative (part 1: at most 100); cost 3a + b.
// (det = 0 is tested in its own CASE branch: AND evaluates both operands, so na % det would still run.)
// Part 2 adds 10000000000000 to both prize coordinates.

CYPHER 25
LET ls = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [t IN split(replace(replace(replace(l, ',', ' '), '+', ' '), '=', ' '), ' ') WHERE t =~ '[0-9]+' | toInteger(t)]]
UNWIND range(0, size(ls) / 3 - 1) AS m
UNWIND [[0, 100], [10000000000000, 1000000000000000]] AS v
WITH ls[3 * m] AS A, ls[3 * m + 1] AS B, ls[3 * m + 2][0] + v[0] AS px, ls[3 * m + 2][1] + v[0] AS py,
     v[1] AS cap, v[0] AS off
WITH off, cap, A[0] * B[1] - A[1] * B[0] AS det, px * B[1] - py * B[0] AS na, A[0] * py - A[1] * px AS nb
WITH off, CASE WHEN det = 0 THEN 0
               WHEN na % det = 0 AND nb % det = 0 AND 0 <= na / det <= cap AND 0 <= nb / det <= cap
               THEN 3 * (na / det) + nb / det ELSE 0 END AS cost
WITH off, sum(cost) AS total
RETURN sum(CASE off WHEN 0 THEN total END) AS part1, sum(CASE WHEN off > 0 THEN total END) AS part2;
