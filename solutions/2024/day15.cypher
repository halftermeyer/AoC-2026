// Advent of Code 2024 - Day 15: Warehouse Woes
// https://adventofcode.com/2024/day/15
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: a reduce over the moves, the warehouse is one flat character list (cell = y * W + x), the robot is
// kept apart (its cell holds '.'). Cells change by slicing: g[..i] + [...] + g[i + k..].
// Part 1: look past the run of boxes in the move direction; if it ends on '.', the first box jumps to that cell.
// Part 2 (double width): horizontal pushes shift the run of box halves by one cell; vertical pushes collect the
// boxes row by row (frontier of cells to check, a ']' means the box starts one cell to the left), and move them
// all unless the frontier touches a wall.

// part 1
CYPHER 25
LET parts = split(replace(trim($data), '\r', ''), '\n\n')
LET rows = [l IN split(parts[0], '\n') WHERE trim(l) <> '' | trim(l)]
LET W = size(rows[0])
LET g0 = coll.flatten([r IN rows | split(r, '')])
LET r0 = head([i IN range(0, size(g0) - 1) WHERE g0[i] = '@'])
LET moves = [m IN split(replace(parts[1], '\n', ''), '') WHERE m IN ['<', '>', '^', 'v'] |
  CASE m WHEN '<' THEN -1 WHEN '>' THEN 1 WHEN '^' THEN -W ELSE W END]
LET fin = reduce(s = [g0[..r0] + ['.'] + g0[r0 + 1..], r0], d IN moves |
  head([k IN [head([k IN range(1, coll.max([W, size(rows)])) WHERE s[0][s[1] + k * d] <> 'O'])] |
    CASE WHEN s[0][s[1] + k * d] = '#' THEN s
         WHEN k = 1 THEN [s[0], s[1] + d]
         ELSE head([g IN [s[0][..s[1] + d] + ['.'] + s[0][s[1] + d + 1..]] |
                [g[..s[1] + k * d] + ['O'] + g[s[1] + k * d + 1..], s[1] + d]]) END]))
RETURN reduce(t = 0, i IN range(0, size(g0) - 1) | t + CASE WHEN fin[0][i] = 'O' THEN 100 * (i / W) + i % W ELSE 0 END) AS part1;

// part 2
CYPHER 25
LET parts = split(replace(trim($data), '\r', ''), '\n\n')
LET rows = [l IN split(parts[0], '\n') WHERE trim(l) <> '' | trim(l)]
LET H = size(rows)
LET W = 2 * size(rows[0])
LET g0 = coll.flatten([r IN rows | [c IN split(r, '') |
  CASE c WHEN '#' THEN ['#', '#'] WHEN 'O' THEN ['[', ']'] WHEN '@' THEN ['@', '.'] ELSE ['.', '.'] END]])
LET g1 = coll.flatten(g0)
LET r0 = head([i IN range(0, size(g1) - 1) WHERE g1[i] = '@'])
LET moves = [m IN split(replace(parts[1], '\n', ''), '') WHERE m IN ['<', '>', '^', 'v'] |
  CASE m WHEN '<' THEN -1 WHEN '>' THEN 1 WHEN '^' THEN -W ELSE W END]
LET fin = reduce(s = [g1[..r0] + ['.'] + g1[r0 + 1..], r0], d IN moves |
  head([g IN [s[0]] | head([r IN [s[1]] |
  CASE WHEN g[r + d] = '#' THEN s
       WHEN g[r + d] = '.' THEN [g, r + d]
       WHEN abs(d) = 1 THEN
         head([k IN [head([k IN range(1, W) WHERE g[r + k * d] <> '[' AND g[r + k * d] <> ']'])] |
           CASE WHEN g[r + k * d] = '#' THEN s
                WHEN d = 1 THEN [g[..r + 1] + ['.'] + g[r + 1..r + k] + g[r + k + 1..], r + 1]
                ELSE [g[..r - k] + g[r - k + 1..r] + ['.'] + g[r..], r - 1] END])
       ELSE
         // st = [boxes to move, frontier cells, blocked]
         head([st IN [reduce(st = [[], [r + d], false], it IN range(1, H) |
           CASE WHEN st[2] OR size(st[1]) = 0 THEN st ELSE
             head([nb IN [coll.distinct([c IN st[1] WHERE g[c] = '[' | c] + [c IN st[1] WHERE g[c] = ']' | c - 1])] |
               [st[0] + nb, coll.distinct(coll.flatten([b IN nb | [b + d, b + 1 + d]])),
                size([c IN st[1] WHERE g[c] = '#']) > 0]]) END)] |
           CASE WHEN st[2] THEN s ELSE
             [reduce(t = reduce(t = g, b IN st[0] | t[..b] + ['.', '.'] + t[b + 2..]), b IN st[0] |
                t[..b + d] + ['[', ']'] + t[b + d + 2..]), r + d] END]) END])]))
RETURN reduce(t = 0, i IN range(0, size(g1) - 1) | t + CASE WHEN fin[0][i] = '[' THEN 100 * (i / W) + i % W ELSE 0 END) AS part2;
