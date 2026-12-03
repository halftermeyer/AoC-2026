// Advent of Code 2026 - Day 3: Foggy Forest
// https://adventofcode.com/2026/day/3
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: the 3x3 lattice of trees (part 1 = 5, part 2 = 6). Example 2: a full 5x5 block (30, 50).
// Graph-pattern alternative: day03.graph.cypher.

// part 1: one pass over the rows. A square of side k is two rows k apart with trees in the same two columns
// c and c + k, so each row is reduced to its pairs of trees, keyed c * 1000 + k, and a pair counts once for every
// earlier row k above that has the same pair: the square is counted at its bottom edge.
LET rows = [l IN split($data, '\n') WHERE l <> '']
LET pairs = [row IN rows |
  reduce(p = null, cs IN [[c IN range(0, size(row) - 1) WHERE substring(row, c, 1) = '#']] |
    reduce(q = null, n IN [size(cs)] |
      [x IN range(0, n * n - 1) WHERE x / n < x % n | cs[x / n] * 1000 + cs[x % n] - cs[x / n]]))]
RETURN reduce(s = {seen: [], squares: 0}, r IN range(0, size(pairs) - 1) |
  {seen: s.seen + [pairs[r]],
   squares: s.squares + size([p IN pairs[r] WHERE p % 1000 <= r AND p IN s.seen[r - p % 1000]])}
).squares AS part1;

// part 2: squares at any rotation. A square is a corner a and an edge vector v = (dr, dc); its other corners are
// a + v, a + v + w and a + w with w = (dc, -dr). Going around a square, exactly one of its four edges has dc > 0 and
// dr >= 0, so counting the tree pairs (a, b = a + v) with v in that quadrant whose two other corners are trees
// counts every square once. Corners are checked in a flat boolean list of the grid (O(1) per lookup).
LET rows = [l IN split($data, '\n') WHERE l <> '']
LET h = size(rows)
LET w = size(rows[0])
LET grid = [i IN range(0, h * w - 1) | substring(rows[i / w], i % w, 1) = '#']
LET trees = [i IN range(0, h * w - 1) WHERE grid[i] | [i / w, i % w]]
// tree(r, c), with the bounds checked first (AND does not guard a list index: out of range gives null)
RETURN reduce(n = 0, a IN trees | n + size([b IN trees WHERE b[1] > a[1] AND b[0] >= a[0] AND
  reduce(ok = null, v IN [[b[0] - a[0], b[1] - a[1]]] |
    all(p IN [[b[0] + v[1], b[1] - v[0]], [a[0] + v[1], a[1] - v[0]]] WHERE
      CASE WHEN p[0] >= 0 AND p[0] < h AND p[1] >= 0 AND p[1] < w THEN grid[p[0] * w + p[1]] ELSE false END))])
) AS part2;
