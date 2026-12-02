// Advent of Code 2019 - Day 8: Space Image Format
// https://adventofcode.com/2019/day/8
// The digits are cut into layers of w * h. Part 1: layer with the fewest 0s, ones x twos. Part 2: each pixel is
// the first non-2 digit through the layers; the rows of the image are read as capital letters (4 + 1 columns per
// letter) with the Advent of Code font, as in 2016 day 8 ('?' for an unknown block).
// Example 2 (part 2) is 2 x 2: its rows are .# and #. (no letters to read).
// @params {w: 25, h: 6}
// @example-params {w: 3, h: 2}
// @example2-params {w: 2, h: 2}

CYPHER 25
LET digits = split(trim($data), '')
LET n = $w * $h
LET layers = [k IN range(0, size(digits) / n - 1) | digits[k * n..(k + 1) * n]]
LET fewest = head(coll.sort([l IN layers | [size([d IN l WHERE d = '0']), size([d IN l WHERE d = '1']) * size([d IN l WHERE d = '2'])]]))
LET image = [i IN range(0, n - 1) | head([l IN layers WHERE l[i] <> '2' | l[i]])]
LET rows = [y IN range(0, $h - 1) | string.join([x IN range(0, $w - 1) | CASE image[y * $w + x] WHEN '1' THEN '#' ELSE '.' END], '')]
LET font = [['.##.#..##..######..##..#', 'A'], ['###.#..####.#..##..####.', 'B'], ['.##.#..##...#...#..#.##.', 'C'],
  ['#####...###.#...#...####', 'E'], ['#####...###.#...#...#...', 'F'], ['.##.#..##...#.###..#.###', 'G'],
  ['#..##..######..##..##..#', 'H'], ['.###..#...#...#...#..###', 'I'], ['..##...#...#...##..#.##.', 'J'],
  ['#..##.#.##..#.#.#.#.#..#', 'K'], ['#...#...#...#...#...####', 'L'], ['.##.#..##..##..##..#.##.', 'O'],
  ['###.#..##..####.#...#...', 'P'], ['###.#..##..####.#.#.#..#', 'R'], ['.####...#....##....####.', 'S'],
  ['#..##..##..##..##..#.##.', 'U'], ['#...#....#.#..#...#...#.', 'Y'], ['####...#..#..#..#...####', 'Z']]
LET part2 = string.join([k IN range(0, $w / 5 - 1) | coalesce(head([f IN font
  WHERE f[0] = string.join([r IN rows | substring(r, 5 * k, 4)], '') | f[1]]), '?')], '')
RETURN fewest[1] AS part1, part2, rows;
