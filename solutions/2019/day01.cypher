// Advent of Code 2019 - Day 1: The Tyranny of the Rocket Equation
// https://adventofcode.com/2019/day/1
// Part 2: the fuel chain of a mass shrinks by ~3x per step, so 30 steps cover any 64-bit mass.

CYPHER 25
LET masses = [l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(l))]
RETURN reduce(t = 0, m IN masses | t + m / 3 - 2) AS part1,
       reduce(t = 0, m IN masses |
         t + reduce(s = {mass: m, fuel: 0}, i IN range(1, 30) |
               CASE WHEN s.mass / 3 - 2 > 0
                    THEN {mass: s.mass / 3 - 2, fuel: s.fuel + s.mass / 3 - 2}
                    ELSE s END).fuel) AS part2;
