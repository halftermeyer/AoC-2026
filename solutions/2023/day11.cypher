// Advent of Code 2023 - Day 11: Cosmic Expansion
// https://adventofcode.com/2023/day/11
// @params {factor: 1000000}
// @example-params {factor: 100}
// Example: part 1 = 374, part 2 (factor 100) = 8410.
// No graph: the distance is Manhattan, so each axis is summed on its own. A galaxy's expanded coordinate is
// x + (factor - 1) * (empty columns before x); over the sorted coordinates x_0 <= ... <= x_{m-1}, the sum of all
// pairwise gaps is sum_k x_k * (2k - m + 1).

// part 1 (factor 2)
CYPHER 25
LET rows = [l IN split(trim($data), '\n') | split(trim(l), '')]
LET gal = coll.flatten([r IN range(0, size(rows) - 1) | [c IN range(0, size(rows[0]) - 1) WHERE rows[r][c] = '#' | [r, c]]])
LET grs = [g IN gal | g[0]], gcs = [g IN gal | g[1]]
LET emptyR = [r IN range(0, size(rows) - 1) WHERE NOT r IN grs], emptyC = [c IN range(0, size(rows[0]) - 1) WHERE NOT c IN gcs]
LET xs = coll.sort([r IN grs | r + size([e IN emptyR WHERE e < r])]),
    ys = coll.sort([c IN gcs | c + size([e IN emptyC WHERE e < c])])
LET m = size(gal)
RETURN reduce(s = 0, k IN range(0, m - 1) | s + (xs[k] + ys[k]) * (2 * k - m + 1)) AS part1;

// part 2 ($factor)
CYPHER 25
LET rows = [l IN split(trim($data), '\n') | split(trim(l), '')]
LET gal = coll.flatten([r IN range(0, size(rows) - 1) | [c IN range(0, size(rows[0]) - 1) WHERE rows[r][c] = '#' | [r, c]]])
LET grs = [g IN gal | g[0]], gcs = [g IN gal | g[1]]
LET emptyR = [r IN range(0, size(rows) - 1) WHERE NOT r IN grs], emptyC = [c IN range(0, size(rows[0]) - 1) WHERE NOT c IN gcs]
LET xs = coll.sort([r IN grs | r + ($factor - 1) * size([e IN emptyR WHERE e < r])]),
    ys = coll.sort([c IN gcs | c + ($factor - 1) * size([e IN emptyC WHERE e < c])])
LET m = size(gal)
RETURN reduce(s = 0, k IN range(0, m - 1) | s + (xs[k] + ys[k]) * (2 * k - m + 1)) AS part2;
