// Advent of Code 2026 - Day 10: Icy Expanse
// https://adventofcode.com/2026/day/10
// $data = puzzle input. Statements end with ';' at end of line.
// Example: three regions (28, 36, 48: part 1 = 48384; 21, 16, 34: part 2 = 11424).
// Variants: day10.graph.cypher (cells as nodes, dead ends peeled off until only the robots' routes are left; part 2
// as A* with the joint positions as nodes), day10.annotations.cypher (the same with the cypher-annotations preview).

// part 1: the walls cut every region into separate pockets, each holding one robot and one shelter, and every pocket
// is a tree (no loop: cells - adjacencies = number of pockets). So robots never meet, and each one's fewest moves is
// its distance to its pocket's shelter. One breadth-first search per region starts from all shelters at once; a
// robot reached at step k costs k. In a tree the next ring is just the current ring's neighbours minus the previous
// ring (a cell's only visited neighbour is the one it was reached from), so the search carries two rings, no map.
UNWIND [r IN split($data, '\n\n') WHERE trim(r) <> ''] AS region
LET g = split(trim(region), '')
LET w = size(split(trim(region), '\n')[0]) + 1
LET shelters = [i IN range(0, size(g) - 1) WHERE g[i] = 'S']
LET moves = reduce(s = [[], shelters, 0], k IN range(1, size(g)) |
  CASE WHEN size(s[1]) = 0 THEN s ELSE
    reduce(z = null, ring IN [reduce(acc = [], i IN s[1] |
        acc + [j IN [i - 1, i + 1, i - w, i + w] WHERE g[j] IN ['.', '@', 'S'] AND NOT j IN s[0]])] |
      [s[1], ring, s[2] + k * size([j IN ring WHERE g[j] = '@'])])
  END)[2]
RETURN reduce(p = 1, m IN collect(moves) | p * m) AS part1;

// part 2: one instruction moves every robot of the region, so the search is over the joint position of all robots
// (a list of cell indices), each instruction giving one new joint position. Breadth-first search finds the fewest
// instructions, but the joint positions are far too many (millions for one region), so the search is pruned: a
// robot k steps from its shelter needs at least k more instructions, so h = the largest such distance never
// overestimates. With a bound U, a joint position reached after g instructions is kept only if g + h <= U; when U
// is at least the answer, no optimal route is cut, and the first level that holds a goal is the answer. U starts
// at h for the robots' start and grows by 1, 2, 4, ... until a search succeeds. Within a search, a new level drops
// what the two previous levels already hold (coll.distinct keeps first occurrences): positions seen earlier may be
// explored again, which costs time but never changes the level a goal first appears on.
// The distances to the shelters come from the same rings as part 1, turned into a table by sorting [cell, distance]
// pairs (walls and line breaks get 0, so pair i is cell i).
UNWIND [r IN split($data, '\n\n') WHERE trim(r) <> ''] AS region
LET g = split(trim(region), '')
LET n = size(g)
LET w = size(split(trim(region), '\n')[0]) + 1
LET ok = [c IN g | c IN ['.', '@', 'S']]
LET rings = reduce(s = [[], [], [i IN range(0, n - 1) WHERE g[i] = 'S']], k IN range(1, n) |
  CASE WHEN size(s[2]) = 0 THEN s ELSE
    [s[0] + [s[2]], s[2], coll.flatten([i IN s[2] | [j IN [i - 1, i + 1, i - w, i + w] WHERE ok[j] AND NOT j IN s[1]]])]
  END)[0]
LET dist = [p IN coll.sort(coll.flatten([k IN range(0, size(rings) - 1) | [i IN rings[k] | [i, k]]]) +
  [i IN range(0, n - 1) WHERE NOT ok[i] | [i, 0]]) | p[1]]
LET start = [i IN range(0, n - 1) WHERE g[i] = '@']
LET h0 = coll.max([p IN start | dist[p]])
LET moves = reduce(found = null, slack IN [0, 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048] |
  CASE WHEN found IS NOT NULL THEN found ELSE
    reduce(s = [[], [start], null], lvl IN range(1, h0 + slack) |
      CASE WHEN s[2] IS NOT NULL OR size(s[1]) = 0 THEN s ELSE
        reduce(z = null, next IN [coll.distinct(s[0] + s[1] +
            [js IN coll.flatten([st IN s[1] |
                [d IN [1, -1, w, -w] | [p IN st | CASE WHEN ok[p + d] THEN p + d ELSE p END]]])
             WHERE lvl + coll.max([p IN js | dist[p]]) <= h0 + slack])[size(s[0]) + size(s[1])..]] |
          [s[1], next, CASE WHEN any(js IN next WHERE coll.max([p IN js | dist[p]]) = 0) THEN lvl END])
      END)[2]
  END)
RETURN reduce(p = 1, m IN collect(moves) | p * m) AS part2;
