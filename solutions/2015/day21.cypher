// Advent of Code 2015 - Day 21: RPG Simulator 20XX
// https://adventofcode.com/2015/day/21
// The shop is part of the puzzle text. Every legal loadout is tried (5 weapons x 6 armor choices x 22 ring choices);
// a fight needs no simulation: whoever needs fewer turns to kill wins, the player striking first.
// Example: the boss of the puzzle text against an 8 hit point player (no answer is given for it).
// @example-params {hp: 8}

CYPHER 25
LET boss = [l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(split(l, ':')[1]))]
LET hp = coalesce($hp, 100)
LET weapons = [{c: 8, d: 4, a: 0}, {c: 10, d: 5, a: 0}, {c: 25, d: 6, a: 0}, {c: 40, d: 7, a: 0}, {c: 74, d: 8, a: 0}]
LET armors = [{c: 0, d: 0, a: 0}, {c: 13, d: 0, a: 1}, {c: 31, d: 0, a: 2}, {c: 53, d: 0, a: 3},
              {c: 75, d: 0, a: 4}, {c: 102, d: 0, a: 5}]
LET rings = [{c: 25, d: 1, a: 0}, {c: 50, d: 2, a: 0}, {c: 100, d: 3, a: 0},
             {c: 20, d: 0, a: 1}, {c: 40, d: 0, a: 2}, {c: 80, d: 0, a: 3}]
LET ringSets = [[]] + [r IN rings | [r]] +
               coll.flatten([i IN range(0, 4) | [j IN range(i + 1, 5) | [rings[i], rings[j]]]])
UNWIND weapons AS w
UNWIND armors AS a
UNWIND ringSets AS rs
LET items = [w, a] + rs
LET cost = reduce(t = 0, x IN items | t + x.c)
LET dmg = reduce(t = 0, x IN items | t + x.d)
LET arm = reduce(t = 0, x IN items | t + x.a)
LET hit = CASE WHEN dmg - boss[2] < 1 THEN 1 ELSE dmg - boss[2] END
LET taken = CASE WHEN boss[1] - arm < 1 THEN 1 ELSE boss[1] - arm END
LET wins = (boss[0] + hit - 1) / hit <= (hp + taken - 1) / taken
RETURN min(CASE WHEN wins THEN cost END) AS part1, max(CASE WHEN NOT wins THEN cost END) AS part2;
