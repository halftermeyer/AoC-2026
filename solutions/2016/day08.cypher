// Advent of Code 2016 - Day 8: Two-Factor Authentication
// https://adventofcode.com/2016/day/8
// The screen is a list of rows of 0/1 folded by reduce over the instructions.
// @params {w: 50, h: 6}
// @example-params {w: 7, h: 3}

CYPHER 25
LET ops = [l IN split($data, '\n') WHERE size(l) > 0 | split(l, ' ')]
LET screen = reduce(g = [y IN range(0, $h - 1) | [x IN range(0, $w - 1) | 0]], op IN ops |
  CASE op[0]
    WHEN 'rect' THEN head([ab IN [[toInteger(split(op[1], 'x')[0]), toInteger(split(op[1], 'x')[1])]] |
      [y IN range(0, $h - 1) | [x IN range(0, $w - 1) | CASE WHEN x < ab[0] AND y < ab[1] THEN 1 ELSE g[y][x] END]]])
    ELSE head([ab IN [[toInteger(substring(op[2], 2)), toInteger(op[4])]] |
      CASE op[1]
        WHEN 'row' THEN [y IN range(0, $h - 1) | CASE WHEN y = ab[0]
          THEN [x IN range(0, $w - 1) | g[y][((x - ab[1]) % $w + $w) % $w]] ELSE g[y] END]
        ELSE [y IN range(0, $h - 1) | [x IN range(0, $w - 1) | CASE WHEN x = ab[0]
          THEN g[((y - ab[1]) % $h + $h) % $h][x] ELSE g[y][x] END]]
      END])
  END)

// part 2: the screen shows capital letters, 5 columns each (4 + 1 blank); each 4x6 block (rows joined) is
// looked up in the Advent of Code font (letters seen in AoC puzzles); '?' for an unknown block
LET font = [['.##.#..##..######..##..#', 'A'], ['###.#..####.#..##..####.', 'B'], ['.##.#..##...#...#..#.##.', 'C'],
  ['#####...###.#...#...####', 'E'], ['#####...###.#...#...#...', 'F'], ['.##.#..##...#.###..#.###', 'G'],
  ['#..##..######..##..##..#', 'H'], ['.###..#...#...#...#..###', 'I'], ['..##...#...#...##..#.##.', 'J'],
  ['#..##.#.##..#.#.#.#.#..#', 'K'], ['#...#...#...#...#...####', 'L'], ['.##.#..##..##..##..#.##.', 'O'],
  ['###.#..##..####.#...#...', 'P'], ['###.#..##..####.#.#.#..#', 'R'], ['.####...#....##....####.', 'S'],
  ['#..##..##..##..##..#.##.', 'U'], ['#...#....#.#..#...#...#.', 'Y'], ['####...#..#..#..#...####', 'Z']]
LET rows = [row IN screen | reduce(s = '', p IN row | s + CASE p WHEN 1 THEN '#' ELSE '.' END)]
LET part2 = reduce(s = '', k IN range(0, $w / 5 - 1) | s + coalesce(head([f IN font
  WHERE f[0] = reduce(b = '', r IN rows | b + substring(r, 5 * k, 4)) | f[1]]), '?'))

RETURN reduce(n = 0, row IN screen | n + reduce(m = 0, p IN row | m + p)) AS part1, part2, rows;
