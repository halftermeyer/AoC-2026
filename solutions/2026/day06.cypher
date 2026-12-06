// Advent of Code 2026 - Day 6: Obscured Airfield
// https://adventofcode.com/2026/day/6
// $data = puzzle input. Statements end with ';' at end of line.
// Example: a 3x3 grid of lights (part 1 = 6; part 2 with lights 1, 2, 3 at 11,20 / 10,22 / 12,20: light 7 at 12,22).
// @params {anchors: [[1, 47, 30], [2, 29, 59], [3, 56, 35]], target: 2026}
// @example-params {anchors: [[1, 11, 20], [2, 10, 22], [3, 12, 20]], target: 7}
// Variants: day06.graph.cypher (lights and wires, SHORTEST from the corners), day06.local-callables.cypher (preview).

// part 1: the lights form a square grid of side s, and its 4 corners are the only lights with 2 neighbours. The middle
// light is the one at distance s - 1 from all four corners (a corner is at distance s - 1 from the middle, and only
// the middle is that far from every corner). Distances come from a breadth-first search per corner, run as a reduce
// over rounds on a list of distances (the lights renumbered 0..n-1).
LET lines = [l IN split($data, '\n') WHERE l <> '']
UNWIND lines AS line
UNWIND split(split(line, '-')[1], ',') AS b
UNWIND [[toInteger(split(line, '-')[0]), toInteger(b)], [toInteger(b), toInteger(split(line, '-')[0])]] AS wire
WITH wire[0] AS light, collect(DISTINCT wire[1]) AS neighbours
ORDER BY light
WITH collect(light) AS ids, collect(neighbours) AS nbs
LET n = size(ids)
LET side = toInteger(round(sqrt(n)))
LET pos = [i IN range(0, ids[-1]) | coll.indexOf(ids, i)]
LET adj = [ns IN nbs | [b IN ns | pos[b]]]
LET corners = [i IN range(0, n - 1) WHERE size(adj[i]) = 2]
LET dist = [s IN corners |
  reduce(d = [i IN range(0, n - 1) | CASE i WHEN s THEN 0 END], k IN range(1, 2 * side) |
    [i IN range(0, n - 1) | CASE WHEN d[i] IS NOT NULL THEN d[i] WHEN any(j IN adj[i] WHERE d[j] = k - 1) THEN k END])]
RETURN head([i IN range(0, n - 1) WHERE all(d IN dist WHERE d[i] = side - 1) | ids[i]]) AS part1;

// part 2: lay the grid out, then orient it. Local coordinates come from the distances to two corners on one side;
// then the orientation (one of 8) and the translation that put lights 1, 2, 3 at their coordinates place light 2026.
LET lines = [l IN split($data, '\n') WHERE l <> '']
UNWIND lines AS line
UNWIND split(split(line, '-')[1], ',') AS b
UNWIND [[toInteger(split(line, '-')[0]), toInteger(b)], [toInteger(b), toInteger(split(line, '-')[0])]] AS wire
WITH wire[0] AS light, collect(DISTINCT wire[1]) AS neighbours
ORDER BY light
WITH collect(light) AS ids, collect(neighbours) AS nbs
LET n = size(ids)
LET side = toInteger(round(sqrt(n)))
LET pos = [i IN range(0, ids[-1]) | coll.indexOf(ids, i)]
LET adj = [ns IN nbs | [b IN ns | pos[b]]]
LET corners = [i IN range(0, n - 1) WHERE size(adj[i]) = 2]
LET dA = reduce(d = [i IN range(0, n - 1) | CASE i WHEN corners[0] THEN 0 END], k IN range(1, 2 * side) |
  [i IN range(0, n - 1) | CASE WHEN d[i] IS NOT NULL THEN d[i] WHEN any(j IN adj[i] WHERE d[j] = k - 1) THEN k END])
// local coordinates: with corners A and B at the two ends of one side (distance side - 1), a light at row r and
// column c (A = 0,0 and B = 0,side-1) has dA = r + c and dB = r + side - 1 - c
LET a0 = corners[0]
LET b0 = head([c IN corners WHERE dA[c] = side - 1])
LET dB = reduce(d = [i IN range(0, n - 1) | CASE i WHEN b0 THEN 0 END], k IN range(1, 2 * side) |
  [i IN range(0, n - 1) | CASE WHEN d[i] IS NOT NULL THEN d[i] WHEN any(j IN adj[i] WHERE d[j] = k - 1) THEN k END])
LET loc = [i IN range(0, n - 1) | [(dA[i] + dB[i] - side + 1) / 2, (dA[i] - dB[i] + side - 1) / 2]]
// the 8 orientations of a square: swap the axes or not, then flip each one or not; the translation comes from the
// first anchor, and the orientation is the one that also puts the other anchors in place
LET placed = [t IN [[0, 1, 1], [0, 1, -1], [0, -1, 1], [0, -1, -1], [1, 1, 1], [1, 1, -1], [1, -1, 1], [1, -1, -1]] |
  reduce(r = null, a IN [$anchors[0]] |
    reduce(r2 = null, shift IN [[a[1] - t[1] * loc[pos[a[0]]][t[0]], a[2] - t[2] * loc[pos[a[0]]][1 - t[0]]]] |
      CASE WHEN all(k IN $anchors WHERE t[1] * loc[pos[k[0]]][t[0]] + shift[0] = k[1]
                                     AND t[2] * loc[pos[k[0]]][1 - t[0]] + shift[1] = k[2])
           THEN [t[1] * loc[pos[$target]][t[0]] + shift[0], t[2] * loc[pos[$target]][1 - t[0]] + shift[1]] END))]
RETURN head([xy IN placed WHERE xy IS NOT NULL | toString(xy[0]) + ',' + toString(xy[1])]) AS part2;
