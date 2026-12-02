// Advent of Code 2023 - Day 6: Wait For It
// https://adventofcode.com/2023/day/6
// Example: part 1 = 288, part 2 = 71503.
// No graph, no search: holding the button h ms out of T gives h * (T - h), which beats D for h strictly between
// the roots of h^2 - T h + D = 0. The float root is corrected by one step each way with exact integer tests,
// so the count stays exact for the ~10^15 products of part 2.

// part 1: one race per column
CYPHER 25
LET lines = [l IN split(trim($data), '\n') | [x IN split(trim(split(l, ':')[1]), ' ') WHERE x <> '' | toInteger(x)]]
UNWIND range(0, size(lines[0]) - 1) AS i
LET t = lines[0][i], d = lines[1][i]
LET h0 = toInteger(floor((t - sqrt(t * t - 4 * d)) / 2))
// smallest winning hold: the first of h0 - 1, h0, h0 + 1, h0 + 2 with h * (t - h) > d
LET lo = head([h IN range(h0 - 1, h0 + 2) WHERE h * (t - h) > d])
RETURN reduce(p = 1, w IN collect(t - 2 * lo + 1) | p * w) AS part1;

// part 2: the digits of each line form one number
CYPHER 25
LET lines = [l IN split(trim($data), '\n') | toInteger(replace(split(l, ':')[1], ' ', ''))]
LET t = lines[0], d = lines[1]
LET h0 = toInteger(floor((t - sqrt(t * t - 4 * d)) / 2))
LET lo = head([h IN range(h0 - 1, h0 + 2) WHERE h * (t - h) > d])
RETURN t - 2 * lo + 1 AS part2;
