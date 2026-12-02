// Advent of Code 2024 - Day 4: Ceres Search
// https://adventofcode.com/2024/day/4
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: the grid becomes one list of characters, each row padded with 3 dots on the right and 3 dot rows
// above and below, so the 8 directions are fixed offsets (+-1, +-W, +-W+-1) that never leave the list.

// part 1: XMAS from every X in the 8 directions
CYPHER 25
LET rows = [line IN split($data, '\n') WHERE trim(line) <> '' | trim(line)]
LET W = size(rows[0]) + 3
LET pad = reduce(s = '', i IN range(1, W) | s + '.')
LET c = split(pad + pad + pad + reduce(s = '', r IN rows | s + r + '...') + pad + pad + pad, '')
LET dirs = [-W - 1, -W, -W + 1, -1, 1, W - 1, W, W + 1]
UNWIND [p IN range(0, size(c) - 1) WHERE c[p] = 'X'] AS p
UNWIND dirs AS o
WITH p, o, c WHERE c[p + o] = 'M' AND c[p + 2 * o] = 'A' AND c[p + 3 * o] = 'S'
RETURN count(*) AS part1;

// part 2: an A whose two diagonals each read MAS or SAM
CYPHER 25
LET rows = [line IN split($data, '\n') WHERE trim(line) <> '' | trim(line)]
LET W = size(rows[0]) + 3
LET pad = reduce(s = '', i IN range(1, W) | s + '.')
LET c = split(pad + pad + pad + reduce(s = '', r IN rows | s + r + '...') + pad + pad + pad, '')
RETURN size([p IN range(0, size(c) - 1) WHERE c[p] = 'A'
  AND coll.sort([c[p - W - 1], c[p + W + 1]]) = ['M', 'S']
  AND coll.sort([c[p - W + 1], c[p + W - 1]]) = ['M', 'S']]) AS part2;
