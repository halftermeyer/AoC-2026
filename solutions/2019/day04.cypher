// Advent of Code 2019 - Day 4: Secure Container
// https://adventofcode.com/2019/day/4
// Only non-decreasing digit sequences qualify, so they are generated directly (six nested UNWINDs, 5,005 rows)
// and kept when inside the range. Equal digits are then contiguous: part 1 wants a digit seen at least twice,
// part 2 a digit seen exactly twice.
// Example: a small range around the page's samples (111111, 111122): 10 passwords, 1 for part 2.

CYPHER 25
LET bounds = [x IN split(trim($data), '-') | toInteger(x)]
UNWIND range(0, 9) AS a
UNWIND range(a, 9) AS b
UNWIND range(b, 9) AS c
UNWIND range(c, 9) AS d
UNWIND range(d, 9) AS e
UNWIND range(e, 9) AS f
WITH bounds, [a, b, c, d, e, f] AS ds, ((((a * 10 + b) * 10 + c) * 10 + d) * 10 + e) * 10 + f AS n
WHERE bounds[0] <= n <= bounds[1]
WITH [k IN range(0, 9) | size([x IN ds WHERE x = k])] AS counts
RETURN count(CASE WHEN any(k IN counts WHERE k >= 2) THEN 1 END) AS part1,
       count(CASE WHEN 2 IN counts THEN 1 END) AS part2;
