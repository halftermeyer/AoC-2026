// Advent of Code 2026 - Day 1: Dusty Shed
// https://adventofcode.com/2026/day/1
// $data = puzzle input. Statements end with ';' at end of line.

// part 1: the three most common IDs, multiplied
UNWIND split($data, '\n') AS part_number
WITH part_number, count(part_number) AS occurences
ORDER BY occurences DESC
LIMIT 3
// integer product, exact whatever order the rows come in.
// (toInteger(exp(sum(log(x)))) depends on that order: 533 and 271 tie on my input, and summing
//  the logs as 272, 533, 271 gives 39288495.99999994, which toInteger truncates to 39288495)
RETURN reduce(p = 1, x IN collect(toInteger(part_number)) | p * x) AS part1;

// part 2: the three least common IDs, multiplied
UNWIND split($data, '\n') AS part_number
WITH part_number, count(part_number) AS occurences
ORDER BY occurences ASC
LIMIT 3
// integer product, as in part 1
RETURN reduce(p = 1, x IN collect(toInteger(part_number)) | p * x) AS part2;
