// Advent of Code 2022 - Day 3: Rucksack Reorganization  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/3
// Port: LOAD CSV -> UNWIND split($data, '\n'); linenumber() -> list index;
// apoc.coll.intersection(a, b) -> coll.distinct([x IN a WHERE x IN b]);
// apoc.text.indexOf(letters, c) -> coll.indexOf(split(letters, ''), c).

CYPHER 25
UNWIND split($data, '\n') AS line
WITH size(line)/2 AS half_size, line
WITH
    split(left(line,half_size),'') AS half_1,
    split(right(line,half_size),'') AS half_2, line
WITH coll.distinct([x IN half_1 WHERE x IN half_2])[0] AS intersection
WITH
    'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ' AS letters, intersection
WITH coll.indexOf(split(letters, ''), intersection) +1 AS priority
RETURN sum(priority) AS part1;

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS index
WITH lines[index-1] AS line, index
WITH line, (index-1) / 3 AS group, index
WITH group, collect(line) AS bags
WITH group, [x IN bags | split(x, '')] AS bags
WITH reduce(s = split('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ',''),
x IN bags | coll.distinct([y IN s WHERE y IN x]))[0] AS group_badge
WITH
    'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ' AS letters, group_badge
WITH coll.indexOf(split(letters, ''), group_badge) +1 AS priority
RETURN sum(priority) AS part2;
