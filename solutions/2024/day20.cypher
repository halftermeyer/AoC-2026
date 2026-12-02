// Advent of Code 2024 - Day 20: Race Condition
// https://adventofcode.com/2024/day/20
// $data = puzzle input. Statements end with ';' at end of line.
// @example-params {min1: 10, min2: 50}
// @params {min1: 100, min2: 100}
// No graph: the track is a single lane, so a walk from S (next = the open neighbour that is not the previous
// cell) gives the path in order, built in chunks of 100 steps to keep the list appends cheap. D[cell] = index
// of the cell on the path (-1 for walls). A cheat from path index i to cell t at Manhattan distance m <= R
// saves D[t] - i - m; each path cell scans the diamond of offsets of radius R (2, then 20). The example
// counts the cheats saving at least 10 (part 1) and 50 (part 2) picoseconds.

CYPHER 25
LET rows = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET H = size(rows)
LET W = size(rows[0])
LET g = split(string.join(rows, ''), '')
LET start = coll.indexOf(g, 'S')
LET fin = coll.indexOf(g, 'E')
LET walk = reduce(acc = [[-1, start]], chunk IN range(1, 200) | CASE WHEN acc[0][1] = fin THEN acc ELSE
  head([part IN [reduce(st = [acc[0][0], acc[0][1]], step IN range(1, 100) | CASE WHEN st[-1] = fin THEN st ELSE
      st + [head([n IN [st[-1] - W, st[-1] + W, st[-1] - 1, st[-1] + 1] WHERE g[n] <> '#' AND n <> st[-2]])] END)] |
    [part[-2..]] + acc[1..] + [part[2..]]]) END)
LET path = [start] + coll.flatten(walk[1..])
LET D = [c IN range(0, W * H - 1) | CASE WHEN g[c] = '#' THEN -1 ELSE coll.indexOf(path, c) END]
UNWIND [[2, $min1], [20, $min2]] AS rm
LET offs = coll.flatten([dy IN range(-rm[0], rm[0]) |
  [dx IN range(-rm[0], rm[0]) WHERE 2 <= abs(dy) + abs(dx) <= rm[0] | [dy, dx, abs(dy) + abs(dx)]]])
UNWIND range(0, size(path) - 1) AS i
LET y = path[i] / W
LET x = path[i] % W
WITH rm, size([o IN offs WHERE 0 <= y + o[0] < H AND 0 <= x + o[1] < W AND
  D[path[i] + o[0] * W + o[1]] - i - o[2] >= rm[1]]) AS n
WITH rm, sum(n) AS total
WITH collect([rm[0], total]) AS res
RETURN [r IN res WHERE r[0] = 2][0][1] AS part1, [r IN res WHERE r[0] = 20][0][1] AS part2;
