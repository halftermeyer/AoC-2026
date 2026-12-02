// Advent of Code 2023 - Day 5: If You Give A Seed A Fertilizer
// https://adventofcode.com/2023/day/5
// Example: part 1 = 35, part 2 = 46.
// No graph: the seven maps are lists of [destination, source, length] rules.
// Part 1 folds each seed through the maps. Part 2 folds half-open intervals [start, end) instead (the seed
// ranges are billions wide): each interval is cut at every rule boundary inside it, and each piece is shifted
// by the offset of the rule that contains its start (or kept as is).

// part 1
CYPHER 25
LET blocks = split(trim($data), '\n\n')
LET seeds = [x IN split(trim(split(blocks[0], ':')[1]), ' ') WHERE x <> '' | toInteger(x)]
LET maps = [b IN blocks[1..] | [l IN split(b, '\n')[1..] WHERE trim(l) <> '' | [x IN split(trim(l), ' ') | toInteger(x)]]]
UNWIND seeds AS seed
RETURN min(reduce(v = seed, m IN maps |
  coalesce(head([r IN m WHERE r[1] <= v < r[1] + r[2] | v - r[1] + r[0]]), v))) AS part1;

// part 2
CYPHER 25
LET blocks = split(trim($data), '\n\n')
LET seeds = [x IN split(trim(split(blocks[0], ':')[1]), ' ') WHERE x <> '' | toInteger(x)]
LET maps = [b IN blocks[1..] | [l IN split(b, '\n')[1..] WHERE trim(l) <> '' | [x IN split(trim(l), ' ') | toInteger(x)]]]
LET intervals = [i IN range(0, size(seeds) - 1, 2) | [seeds[i], seeds[i] + seeds[i + 1]]]
LET final = reduce(iv = intervals, m IN maps |
  reduce(acc = [], p IN iv |
    acc + [cuts IN [coll.sort(coll.distinct([p[0], p[1]] +
                      [c IN coll.flatten([r IN m | [r[1], r[1] + r[2]]]) WHERE p[0] < c < p[1]]))] |
            [k IN range(0, size(cuts) - 2) |
              [off IN [coalesce(head([r IN m WHERE r[1] <= cuts[k] < r[1] + r[2] | r[0] - r[1]]), 0)] |
                [cuts[k] + off, cuts[k + 1] + off]][0]]][0]))
RETURN coll.min([p IN final | p[0]]) AS part2;
