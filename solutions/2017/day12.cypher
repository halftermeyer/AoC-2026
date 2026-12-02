// Advent of Code 2017 - Day 12: Digital Plumber
// https://adventofcode.com/2017/day/12
// CS: Connected components by min-label propagation to a fixed point | Graph: adjacency lists

CYPHER 25
LET adj = [l IN split($data, '\n') WHERE size(trim(l)) > 0 |
  [x IN split(split(trim(l), ' <-> ')[1], ', ') | toInteger(x)]]
LET n = size(adj)
// each program takes the smallest label among itself and its neighbours, until nothing changes
LET labels = reduce(s = {lab: range(0, n-1), done: false}, _ IN range(1, n) |
  CASE WHEN s.done THEN s ELSE
    head([nl IN [[i IN range(0, n-1) | coll.min([s.lab[i]] + [j IN adj[i] | s.lab[j]])]] |
      {lab: nl, done: nl = s.lab}])
  END).lab
LET part1 = size([x IN labels WHERE x = 0])
LET part2 = size(coll.distinct(labels))
RETURN part1, part2;
