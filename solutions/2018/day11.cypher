// Advent of Code 2018 - Day 11: Chronal Charge  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2018/day/11
// Port: the serial number was hard-coded (the real input) -> read from $data. Part 2: the two WITH steps
// carrying each size's 90k-map result list through 30 rows hit the known 256 MB WITH limit (270 MB, 1.2 GB RSS)
// -> folded into the one reduce that keeps the best square. Sizes 1..30 only, as in the original.
// AoC 2018 Day 11 Part 1 — Best 3x3 square

CYPHER 25
LET serial = toInteger(trim($data))

LET grid = [y IN range(1, 300) |
  [x IN range(1, 300) |
    ((((x + 10) * y + serial) * (x + 10)) / 100) % 10 - 5
  ]
]

LET results = [ty IN range(0, 297) |
  [tx IN range(0, 297) |
    {x: tx+1, y: ty+1, power:
      grid[ty][tx] + grid[ty][tx+1] + grid[ty][tx+2] +
      grid[ty+1][tx] + grid[ty+1][tx+1] + grid[ty+1][tx+2] +
      grid[ty+2][tx] + grid[ty+2][tx+1] + grid[ty+2][tx+2]
    }
  ]
]

LET flat = reduce(acc = [], row IN results | acc + row)
LET best = reduce(b = {x:0, y:0, power:-999}, r IN flat |
  CASE WHEN r.power > b.power THEN r ELSE b END
)
RETURN best.x + ',' + best.y AS part1, best.power AS power;
// AoC 2018 Day 11 Part 2 — Best NxN square (any size)
// Uses row prefix sums for efficient computation

CYPHER 25
LET serial = toInteger(trim($data))

LET grid = [y IN range(1, 300) |
  [x IN range(1, 300) |
    ((((x + 10) * y + serial) * (x + 10)) / 100) % 10 - 5
  ]
]

LET row_prefix = [y IN range(0, 299) |
  reduce(acc = [0], x IN range(0, 299) | acc + [acc[-1] + grid[y][x]])
]

UNWIND range(1, 30) AS s
WITH s, reduce(b = {x:0, y:0, s:0, power:-999}, r IN reduce(acc = [], row IN
  [ty IN range(0, 300-s) |
    [tx IN range(0, 300-s) |
      {x: tx+1, y: ty+1, s: s, power:
        reduce(p = 0, dy IN range(0, s-1) | p + row_prefix[ty+dy][tx+s] - row_prefix[ty+dy][tx])
      }
    ]
  ] | acc + row) |
  CASE WHEN r.power > b.power THEN r ELSE b END
) AS best
ORDER BY best.power DESC
LIMIT 1
RETURN best.x + ',' + best.y + ',' + best.s AS part2, best.power AS power;
