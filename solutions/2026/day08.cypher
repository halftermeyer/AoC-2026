// Advent of Code 2026 - Day 8: Word Pass
// https://adventofcode.com/2026/day/8
// $data = puzzle input. Statements end with ';' at end of line.
// Example: seed abcde, password from letter 60, 8 letters (part 1 = dceacbed, part 2 = edebcaac).
// Variants: day08.graph.cypher (letters as nodes, each COPY_OF an earlier one, walked back to the seed),
// day08.paths.cypher (the same walk, built as a path with the path-construction and path-concatenation previews).

// part 1: never build the string. Step N appends N letters at positions B .. B + N - 1 (0-based, B = s + N(N - 1) / 2
// for a seed of s letters), and the letter at B + k is a copy of the letter at (N - 1) + (N - 1 - k) = 2N - 2 - k. So a
// position past the seed maps to a much earlier one (about 2 sqrt(2p)): follow that a few times down to the seed.
// N, the step that wrote position p, is the smallest N with N(N + 1) / 2 > p - s: the square root gives it, give or
// take one (floats), and the CASE fixes that.
LET lines = split($data, '\n')
LET seed = split(split(lines[0], ': ')[1], '')
LET start = toInteger(split(lines[1], ': ')[1])
LET length = toInteger(split(lines[2], ': ')[1])
LET s = size(seed)
RETURN reduce(word = '', i IN range(start - 1, start + length - 2) |
  word + seed[reduce(p = i, hop IN range(1, 64) |
    CASE WHEN p < s THEN p ELSE
      reduce(m = p - s, n0 IN [toInteger(floor((sqrt(8.0 * (p - s) + 1) - 1) / 2))] |
        reduce(r = null, n IN [CASE WHEN n0 * (n0 + 1) / 2 > m THEN n0
                                    WHEN (n0 + 1) * (n0 + 2) / 2 <= m THEN n0 + 2
                                    ELSE n0 + 1 END] |
          2 * n - 2 - (m - (n - 1) * n / 2)))
    END)]) AS part1;

// part 2: the password starts 10^14 letters further. The string is never built, so nothing changes: a letter that far
// out is copied from around position 2 sqrt(2 * 10^14) ~ 6 * 10^7, which is copied from ~ 2 * 10^4, and so on: about
// eight hops down to the seed. Integers stay far from overflow (N(N + 1) ~ 2 * 10^14).
LET lines = split($data, '\n')
LET seed = split(split(lines[0], ': ')[1], '')
LET start = toInteger(split(lines[1], ': ')[1]) + 100_000_000_000_000
LET length = toInteger(split(lines[2], ': ')[1])
LET s = size(seed)
RETURN reduce(word = '', i IN range(start - 1, start + length - 2) |
  word + seed[reduce(p = i, hop IN range(1, 64) |
    CASE WHEN p < s THEN p ELSE
      reduce(m = p - s, n0 IN [toInteger(floor((sqrt(8.0 * (p - s) + 1) - 1) / 2))] |
        reduce(r = null, n IN [CASE WHEN n0 * (n0 + 1) / 2 > m THEN n0
                                    WHEN (n0 + 1) * (n0 + 2) / 2 <= m THEN n0 + 2
                                    ELSE n0 + 1 END] |
          2 * n - 2 - (m - (n - 1) * n / 2)))
    END)]) AS part2;
