// Advent of Code 2023 - Day 9: Mirage Maintenance
// https://adventofcode.com/2023/day/9
// Example: part 1 = 114, part 2 = 2.
// No graph, no difference pyramid: a sequence whose n-th differences vanish satisfies
// sum_{i=0..n} (-1)^(n-i) C(n, i) a_i = 0, so the next value is a_n = sum_{i<n} (-1)^(n-1-i) C(n, i) a_i.
// Part 2 is the same extrapolation on the reversed sequence.

// part 1
CYPHER 25
UNWIND split(trim($data), '\n') AS line
LET a = [x IN split(trim(line), ' ') WHERE x <> '' | toInteger(x)]
LET n = size(a)
RETURN sum(reduce(s = 0, i IN range(0, n - 1) |
  s + CASE (n - 1 - i) % 2 WHEN 0 THEN 1 ELSE -1 END
        * reduce(c = 1, j IN range(1, i) | c * (n - j + 1) / j) * a[i])) AS part1;

// part 2
CYPHER 25
UNWIND split(trim($data), '\n') AS line
LET a = reverse([x IN split(trim(line), ' ') WHERE x <> '' | toInteger(x)])
LET n = size(a)
RETURN sum(reduce(s = 0, i IN range(0, n - 1) |
  s + CASE (n - 1 - i) % 2 WHEN 0 THEN 1 ELSE -1 END
        * reduce(c = 1, j IN range(1, i) | c * (n - j + 1) / j) * a[i])) AS part2;
