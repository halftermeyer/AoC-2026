// Advent of Code 2020 - Day 9: Encoding Error
// https://adventofcode.com/2020/day/9
// $data = puzzle input. Statements end with ';' at end of line.
// Example (preamble 5): part 1 = 127, part 2 = 62.
// @params {preamble: 25}
// @example-params {preamble: 5}

CYPHER 25
LET xs = [l IN split($data, '\n') WHERE trim(l) <> '' | toInteger(trim(l))]
LET p = $preamble
// part 1: first number that is not the sum of two different numbers among the previous p
LET bad = head([i IN range(p, size(xs) - 1)
  WHERE NOT any(a IN xs[i - p..i] WHERE (xs[i] - a) IN xs[i - p..i] AND xs[i] - a <> a) | xs[i]])
// part 2: prefix sums; a run xs[i..j) sums to bad when pre[j] = pre[i] + bad (and has >= 2 numbers)
LET pre = reduce(acc = [0], x IN xs | acc + (acc[-1] + x))
LET i = head([i IN range(0, size(xs) - 1) WHERE (pre[i] + bad) IN pre[i + 2..]])
LET j = coll.indexOf(pre, pre[i] + bad)
RETURN bad AS part1,
       coll.min(xs[i..j]) + coll.max(xs[i..j]) AS part2;
