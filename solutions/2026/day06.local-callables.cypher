// Advent of Code 2026 - Day 6, exploratory variant: the breadth-first search as a local function.
// DEFINE FUNCTION is a Relate preview (local-callables). A function's body returns one value
// (LIMIT 1 or an aggregate), it can't call itself, and it only exists in its own statement.
// @preview local-callables
// @params {anchors: [[1, 47, 30], [2, 29, 59], [3, 56, 35]], target: 2026}
// @example-params {anchors: [[1, 11, 20], [2, 10, 22], [3, 12, 20]], target: 7}

// part 1: the middle light is at distance side - 1 from the 4 corners (the lights with 2 neighbours)
DEFINE FUNCTION distances(adj, source, rounds) {
  // breadth-first from `source`: the list of distances of lights 0..n-1
  RETURN reduce(d = [i IN range(0, size(adj) - 1) | CASE i WHEN source THEN 0 END], k IN range(1, rounds) |
    [i IN range(0, size(adj) - 1) |
      CASE WHEN d[i] IS NOT NULL THEN d[i] WHEN any(j IN adj[i] WHERE d[j] = k - 1) THEN k END]) AS d LIMIT 1
}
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
LET dist = [s IN range(0, n - 1) WHERE size(adj[s]) = 2 | distances(adj, s, 2 * side)]
RETURN head([i IN range(0, n - 1) WHERE all(d IN dist WHERE d[i] = side - 1) | ids[i]]) AS part1;

// part 2: local coordinates from the distances to two corners on one side, then the orientation that fits lights 1-3
DEFINE FUNCTION distances(adj, source, rounds) {
  RETURN reduce(d = [i IN range(0, size(adj) - 1) | CASE i WHEN source THEN 0 END], k IN range(1, rounds) |
    [i IN range(0, size(adj) - 1) |
      CASE WHEN d[i] IS NOT NULL THEN d[i] WHEN any(j IN adj[i] WHERE d[j] = k - 1) THEN k END]) AS d LIMIT 1
}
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
LET dA = distances(adj, corners[0], 2 * side)
// local coordinates: with corners A and B at the two ends of one side (distance side - 1), a light at row r and
// column c (A = 0,0 and B = 0,side-1) has dA = r + c and dB = r + side - 1 - c
LET a0 = corners[0]
LET b0 = head([c IN corners WHERE dA[c] = side - 1])
LET dB = distances(adj, b0, 2 * side)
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
