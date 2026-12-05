// Advent of Code 2026 - Day 5: Rhythmic Factory
// https://adventofcode.com/2026/day/5
// $data = puzzle input. Statements end with ';' at end of line.
// Example: [9] [*9] [/2] [1->9] [oct] [bksp] (part 1 = 4268, part 2 = 35332647).
// Variants: day05.graph.cypher (values as nodes, presses as relationships), day05.local-callables.cypher (preview).
// @params {presses: 3, digits: 4}
// @example-params {presses: 3, digits: 4}

// A button acts on the number: [A] appends digits, [*A] / [/A] multiply / divide (rounding down), [A->B] replaces a
// digit, [oct] reads the octal digits as a decimal number, [bksp] drops the last digit.

// part 1: breadth-first over the values on the screen. Each round presses every button on every value reached so
// far (one flat list comprehension: value x / nb, button x % nb) and keeps the distinct values; after 3 rounds the
// list holds everything reachable in at most 3 presses.
LET buttons = [b IN split(replace(replace($data, '[', ''), ']', ' '), ' ') WHERE trim(b) <> '' | trim(b)]
LET nb = size(buttons)
LET reached = reduce(seen = [0], round IN range(1, $presses) |
  coll.distinct(seen + [x IN range(0, size(seen) * nb - 1) |
    reduce(w = null, v IN [seen[x / nb]] | reduce(w2 = null, b IN [buttons[x % nb]] |
      CASE
        WHEN b = 'bksp' THEN v / 10
        WHEN b = 'oct' THEN reduce(o = {n: v, r: 0, p: 1}, i IN range(1, 30) |
                              {n: o.n / 8, r: o.r + o.n % 8 * o.p, p: CASE WHEN o.n > 0 THEN o.p * 10 ELSE o.p END}).r
        WHEN b STARTS WITH '*' THEN v * toInteger(substring(b, 1))
        WHEN b STARTS WITH '/' THEN v / toInteger(substring(b, 1))
        WHEN b CONTAINS '->' THEN toInteger(replace(toString(v), split(b, '->')[0], split(b, '->')[1]))
        WHEN v = 0 THEN toInteger(b)
        ELSE toInteger(toString(v) + b)
      END))]))
RETURN reduce(total = 0, v IN reached | total + v) AS part1;

// part 2: any number of presses, but a press that would show more than 4 digits does nothing, so at most 10,000
// values exist. The same rounds run until a round adds nothing (the CASE then skips the remaining rounds). Every
// round presses from every value seen, not just the new ones: that avoids a membership test per value (`IN` on a
// list is linear) and costs only ~14 rounds x 9 buttons x ~9,000 values.
LET buttons = [b IN split(replace(replace($data, '[', ''), ']', ' '), ' ') WHERE trim(b) <> '' | trim(b)]
LET nb = size(buttons)
LET top = toInteger(10 ^ $digits) - 1
LET reached = reduce(s = {seen: [0], done: false}, round IN range(1, top + 1) |
  CASE WHEN s.done THEN s ELSE
    reduce(r = null, next IN [coll.distinct(s.seen + [x IN range(0, size(s.seen) * nb - 1) |
      reduce(w = null, v IN [s.seen[x / nb]] | reduce(w2 = null, b IN [buttons[x % nb]] |
        reduce(w3 = null, t IN [CASE
            WHEN b = 'bksp' THEN v / 10
            WHEN b = 'oct' THEN reduce(o = {n: v, r: 0, p: 1}, i IN range(1, 30) |
                                  {n: o.n / 8, r: o.r + o.n % 8 * o.p, p: CASE WHEN o.n > 0 THEN o.p * 10 ELSE o.p END}).r
            WHEN b STARTS WITH '*' THEN v * toInteger(substring(b, 1))
            WHEN b STARTS WITH '/' THEN v / toInteger(substring(b, 1))
            WHEN b CONTAINS '->' THEN toInteger(replace(toString(v), split(b, '->')[0], split(b, '->')[1]))
            WHEN v = 0 THEN toInteger(b)
            ELSE toInteger(toString(v) + b)
          END] | CASE WHEN t > top THEN v ELSE t END)))])] |
      {seen: next, done: size(next) = size(s.seen)})
  END).seen
RETURN reduce(total = 0, v IN reached | total + v) AS part2;
