// Advent of Code 2023 - Day 8: Haunted Wasteland
// https://adventofcode.com/2023/day/8
// Example = the first part 1 example (part 1: 2). Example 2 = the part 2 example (part 2: 6).
// No graph: the network is two lists of node indexes (left[i], right[i]). One pass over the n instructions is
// precomputed for every node (where it ends after n steps, and the first step at which it is on a target), then
// the walk jumps a whole pass at a time. Part 2 assumes, as the puzzle's input is built, that each ghost's first
// Z is reached after a whole number of its cycle: the answer is the LCM of the first-hit step counts.

// part 1: AAA to ZZZ
CYPHER 25
LET parts = split(trim($data), '\n\n')
LET ins = split(trim(parts[0]), '')
LET lines = [l IN split(parts[1], '\n') WHERE trim(l) <> '' | replace(replace(replace(replace(l, ' ', ''), '(', ''), ')', ''), '=', ',')]
LET names = [l IN lines | split(l, ',')[0]]
LET left = [l IN lines | coll.indexOf(names, split(l, ',')[1])]
LET right = [l IN lines | coll.indexOf(names, split(l, ',')[2])]
LET target = [nm IN names | nm = 'ZZZ']
// one pass from every node: [node after the pass, first step (1..n) on a target or -1]
LET pass = [u IN range(0, size(names) - 1) |
  reduce(s = [u, -1], k IN range(1, size(ins)) |
    [p IN [CASE ins[k - 1] WHEN 'L' THEN left[s[0]] ELSE right[s[0]] END] |
      [p, CASE WHEN s[1] < 0 AND target[p] THEN k ELSE s[1] END]][0])]
LET start = coll.indexOf(names, 'AAA')
// [node, steps so far, answer or -1]; a node on a cycle without ZZZ would leave -1 after size(names) passes
LET walk = reduce(s = [start, 0, -1], i IN range(1, size(names) + 1) |
  CASE WHEN s[2] >= 0 OR s[0] < 0 THEN s
       WHEN pass[s[0]][1] >= 0 THEN [s[0], s[1], s[1] + pass[s[0]][1]]
       ELSE [pass[s[0]][0], s[1] + size(ins), -1] END)
RETURN CASE WHEN walk[2] >= 0 THEN walk[2] END AS part1;

// part 2: every node ending in A at once, until all end in Z
CYPHER 25
LET parts = split(trim($data), '\n\n')
LET ins = split(trim(parts[0]), '')
LET lines = [l IN split(parts[1], '\n') WHERE trim(l) <> '' | replace(replace(replace(replace(l, ' ', ''), '(', ''), ')', ''), '=', ',')]
LET names = [l IN lines | split(l, ',')[0]]
LET left = [l IN lines | coll.indexOf(names, split(l, ',')[1])]
LET right = [l IN lines | coll.indexOf(names, split(l, ',')[2])]
LET target = [nm IN names | nm ENDS WITH 'Z']
LET pass = [u IN range(0, size(names) - 1) |
  reduce(s = [u, -1], k IN range(1, size(ins)) |
    [p IN [CASE ins[k - 1] WHEN 'L' THEN left[s[0]] ELSE right[s[0]] END] |
      [p, CASE WHEN s[1] < 0 AND target[p] THEN k ELSE s[1] END]][0])]
UNWIND [i IN range(0, size(names) - 1) WHERE names[i] ENDS WITH 'A'] AS start
LET walk = reduce(s = [start, 0, -1], i IN range(1, size(names) + 1) |
  CASE WHEN s[2] >= 0 THEN s
       WHEN pass[s[0]][1] >= 0 THEN [s[0], s[1], s[1] + pass[s[0]][1]]
       ELSE [pass[s[0]][0], s[1] + size(ins), -1] END)
WITH collect(walk[2]) AS hits
// lcm(a, b) = a / gcd(a, b) * b, gcd by Euclid in a bounded reduce
RETURN reduce(l = 1, h IN hits |
  l / reduce(g = [l, h], i IN range(1, 100) | CASE g[1] WHEN 0 THEN g ELSE [g[1], g[0] % g[1]] END)[0] * h) AS part2;
