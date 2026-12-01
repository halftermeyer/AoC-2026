// Advent of Code 2026 - Day 1: Dusty Shed
// https://adventofcode.com/2026/day/1
// $data = puzzle input. Statements end with ';' at end of line.

// part 1: the three most common IDs, multiplied
UNWIND split($data, '\n') AS part_number
WITH part_number, count(part_number) AS occurences
ORDER BY occurences DESC
LIMIT 3
// exact product (exp(sum(log(x))) gives 39288495.99… on part 1, truncated to …495)
RETURN reduce(p = 1, x IN collect(toInteger(part_number)) | p * x) AS part1;

// part 2: the three least common IDs, multiplied
UNWIND split($data, '\n') AS part_number
WITH part_number, count(part_number) AS occurences
ORDER BY occurences ASC
LIMIT 3
// exact product, as in part 1
RETURN reduce(p = 1, x IN collect(toInteger(part_number)) | p * x) AS part2;
