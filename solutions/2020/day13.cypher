// Advent of Code 2020 - Day 13: Shuttle Search
// https://adventofcode.com/2020/day/13
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 295, part 2 = 1068781.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET t0 = toInteger(lines[0])
LET fields = split(lines[1], ',')
LET buses = [i IN range(0, size(fields) - 1) WHERE fields[i] <> 'x' | [toInteger(fields[i]), i]]
// part 1: wait for bus b is (b - t0 mod b) mod b
LET waits = [b IN buses | [(b[0] - t0 % b[0]) % b[0], b[0]]]
LET best = head([w IN waits WHERE w[0] = coll.min([v IN waits | v[0]])])
// part 2: sieve (Chinese remainder, ids are pairwise coprime). Keep t (solution so far) and step (product
// of the ids so far); for the next bus find the k in [0, id) with (t + k * step + offset) mod id = 0,
// computed mod id so that k * step never overflows 64 bits. t < step <= product of all ids (~1e15 here).
LET crt = reduce(s = [0, 1], b IN buses |
  [s[0] + s[1] * head([k IN range(0, b[0] - 1)
      WHERE (s[0] % b[0] + k * (s[1] % b[0]) + b[1]) % b[0] = 0]),
   s[1] * b[0]])
RETURN best[0] * best[1] AS part1,
       crt[0] AS part2;
