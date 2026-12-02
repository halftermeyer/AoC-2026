// Advent of Code 2024 - Day 3: Mull It Over
// https://adventofcode.com/2024/day/3
// $data = puzzle input. Statements end with ';' at end of line.
// Example = the part 1 example (part 1: 161). Example 2 = the part 2 example (part 2: 48).
// No graph: split on 'mul(' and keep the pieces that start with X,Y) (1-3 digits each).
// Part 2: split on 'do()', and keep each chunk only up to its first "don't()". The program is one string
// (the enabled state carries across lines).

// part 1
CYPHER 25
UNWIND split($data, 'mul(')[1..] AS piece
WITH piece WHERE left(piece, 8) =~ '(?s)[0-9]{1,3},[0-9]{1,3}\\).*'
WITH split(piece, ')')[0] AS args
RETURN sum(toInteger(split(args, ',')[0]) * toInteger(split(args, ',')[1])) AS part1;

// part 2
CYPHER 25
UNWIND split($data, 'do()') AS chunk
UNWIND split(split(chunk, "don't()")[0], 'mul(')[1..] AS piece
WITH piece WHERE left(piece, 8) =~ '(?s)[0-9]{1,3},[0-9]{1,3}\\).*'
WITH split(piece, ')')[0] AS args
RETURN sum(toInteger(split(args, ',')[0]) * toInteger(split(args, ',')[1])) AS part2;
