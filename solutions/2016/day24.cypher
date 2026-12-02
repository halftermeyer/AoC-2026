// Advent of Code 2016 - Day 24: Air Duct Spelunking
// https://adventofcode.com/2016/day/24
// BFS from each numbered point on the flat grid (the next frontier is the neighbours of the current one minus
// the current and previous frontiers: enough in an undirected graph), giving the distance matrix between the
// points; then the shortest route over all (k-1)! orders of the other points (part 2: plus the way back to 0).

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE l <> '']
LET w = size(rows[0])
LET grid = split(string.join(rows, ''), '')
LET digits = [c IN grid WHERE c >= '0' AND c <= '9']
LET k = size(digits)
LET pos = [d IN range(0, k - 1) | coll.indexOf(grid, toString(d))]
LET dist = [src IN pos |
  reduce(s = {prev: [], front: [src], d: 0, found: [x IN range(0, k - 1) | -1]}, _ IN range(1, size(grid)) |
    CASE WHEN size(s.front) = 0 THEN s ELSE
    head([hits IN [[c IN s.front WHERE grid[c] >= '0' AND grid[c] <= '9' | toInteger(grid[c])]] |
      {prev: s.front, d: s.d + 1,
       found: CASE WHEN size(hits) = 0 THEN s.found ELSE [x IN range(0, k - 1) | CASE WHEN x IN hits THEN s.d ELSE s.found[x] END] END,
       front: coll.distinct(coll.flatten([c IN s.front |
         [nb IN [c - 1, c + 1, c - w, c + w] WHERE grid[nb] <> '#' AND NOT nb IN s.front AND NOT nb IN s.prev]]))}])
    END).found]
LET perms = reduce(ps = [[]], _ IN range(1, k - 1) |
  coll.flatten([p IN ps | [x IN range(1, k - 1) WHERE NOT x IN p | p + [x]]]))
LET routes = [p IN perms | reduce(t = {at: 0, len: 0}, x IN p | {at: x, len: t.len + dist[t.at][x]})]
RETURN coll.min([r IN routes | r.len]) AS part1, coll.min([r IN routes | r.len + dist[r.at][0]]) AS part2;
