// Advent of Code 2015 - Day 10: Elves Look, Elves Say  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2015/day/10
// Port: the original's inner reduce appends to a string accumulator (s.result + ...), which is quadratic
// in Relate (killed at 300 s on the real input, 59 s for the example). Rewritten with linear list
// comprehensions (run starts, then string.join). The original only returned part 2 (part 1 = "change 50 to 40"):
// both are computed here.
// 50 iterations of look-and-say producing ~3.6M char string

CYPHER 25
LET input = $data

LET part1 = size(reduce(seq = input, iter IN range(1, 40) |
  head([chars IN [split(seq, '')] |
    head([starts IN [[i IN range(0, size(chars) - 1) WHERE i = 0 OR chars[i] <> chars[i - 1]]] |
      string.join([k IN range(0, size(starts) - 1) |
        toString(coalesce(starts[k + 1], size(chars)) - starts[k]) + chars[starts[k]]], '')
    ])
  ])
))

LET result = reduce(seq = input, iter IN range(1, 50) |
  head([chars IN [split(seq, '')] |
    head([starts IN [[i IN range(0, size(chars) - 1) WHERE i = 0 OR chars[i] <> chars[i - 1]]] |
      string.join([k IN range(0, size(starts) - 1) |
        toString(coalesce(starts[k + 1], size(chars)) - starts[k]) + chars[starts[k]]], '')
    ])
  ])
)

RETURN part1, size(result) AS part2;
