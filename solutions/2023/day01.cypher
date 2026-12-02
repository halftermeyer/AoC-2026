// Advent of Code 2023 - Day 1: Trebuchet?!
// https://adventofcode.com/2023/day/1
// Example = the part 1 example (part 1: 142). Example 2 = the part 2 example (part 2: 281).
// No graph: each line is scanned position by position; part 2 also tries the nine digit words at each position.

// part 1: first and last digit character of each line
CYPHER 25
UNWIND split($data, '\n') AS line
LET ds = [c IN split(line, '') WHERE c IN ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'] | toInteger(c)]
WITH ds WHERE size(ds) > 0
RETURN sum(10 * ds[0] + ds[-1]) AS part1;

// part 2: a digit or a spelled-out digit may start at any position (words may overlap: "eightwo")
CYPHER 25
LET words = ['one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine']
UNWIND split($data, '\n') AS line
LET found = [i IN range(0, size(line) - 1) |
  CASE WHEN substring(line, i, 1) IN ['1', '2', '3', '4', '5', '6', '7', '8', '9']
       THEN toInteger(substring(line, i, 1))
       ELSE head([k IN range(0, 8) WHERE substring(line, i) STARTS WITH words[k] | k + 1]) END]
LET ds = [d IN found WHERE d IS NOT NULL]
WITH ds WHERE size(ds) > 0
RETURN sum(10 * ds[0] + ds[-1]) AS part2;
