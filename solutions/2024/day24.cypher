// Advent of Code 2024 - Day 24: Crossed Wires
// https://adventofcode.com/2024/day/24
// $data = puzzle input. Statements end with ';' at end of line.
// No graph. Part 1: wires numbered; GO[w] = [input 1, op, input 2] of the gate driving wire w; a reduce over
// rounds fills the wire values (-1 = unknown) until every gate has fired; z bits read from the highest down.
// Part 2: the circuit is a ripple-carry adder, so the swapped outputs are the gates that break its shape.
// Rules checked (a wire is reported when its gate breaks one):
//  1. a gate driving a z wire is an XOR, except the last z (the final carry, an OR);
//  2. an XOR whose inputs are not x/y wires drives a z wire;
//  3. an XOR of x/y inputs (except x00/y00) feeds some XOR gate;
//  4. an AND (except x00 AND y00) feeds some OR gate.
// The example (an AND circuit, not an adder) only checks part 1.

// part 1
CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET inits = [l IN lines WHERE l CONTAINS ':' | [split(l, ':')[0], toInteger(trim(split(l, ':')[1]))]]
LET gates = [l IN lines WHERE l CONTAINS '->' | split(replace(l, ' -> ', ' '), ' ')]
LET names = coll.sort(coll.distinct([i IN inits | i[0]] + coll.flatten([g IN gates | [g[0], g[2], g[3]]])))
LET outs = [g IN gates | g[3]]
LET GO = [n IN names | head([k IN [coll.indexOf(outs, n)] WHERE k >= 0 |
  [coll.indexOf(names, gates[k][0]), gates[k][1], coll.indexOf(names, gates[k][2])]])]
LET iv = [i IN inits | i[0]]
LET V0 = [n IN names | head([k IN [coll.indexOf(iv, n)] | CASE WHEN k >= 0 THEN inits[k][1] ELSE -1 END])]
LET V = reduce(V = V0, r IN range(1, 300) | CASE WHEN NOT -1 IN V THEN V ELSE
  [w IN range(0, size(names) - 1) | CASE WHEN V[w] >= 0 THEN V[w] WHEN GO[w] IS NULL THEN -1
     WHEN V[GO[w][0]] < 0 OR V[GO[w][2]] < 0 THEN -1
     WHEN GO[w][1] = 'AND' THEN V[GO[w][0]] * V[GO[w][2]]
     WHEN GO[w][1] = 'OR' THEN coll.max([V[GO[w][0]], V[GO[w][2]]])
     ELSE (V[GO[w][0]] + V[GO[w][2]]) % 2 END] END)
RETURN reduce(n = 0, w IN range(size(names) - 1, 0, -1) |
  CASE WHEN names[w] STARTS WITH 'z' THEN n * 2 + V[w] ELSE n END) AS part1;

// part 2
CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET gates = [l IN lines WHERE l CONTAINS '->' | split(replace(l, ' -> ', ' '), ' ')]
LET zmax = coll.max([g IN gates WHERE g[3] STARTS WITH 'z' | g[3]])
LET xy = [g IN gates | [g[0] STARTS WITH 'x' OR g[0] STARTS WITH 'y', g[2] STARTS WITH 'x' OR g[2] STARTS WITH 'y']]
LET bad = coll.distinct(
  [g IN gates WHERE g[3] STARTS WITH 'z' AND g[1] <> 'XOR' AND g[3] <> zmax | g[3]] +
  [i IN range(0, size(gates) - 1) WHERE gates[i][1] = 'XOR' AND NOT xy[i][0] AND NOT xy[i][1]
     AND NOT gates[i][3] STARTS WITH 'z' | gates[i][3]] +
  [i IN range(0, size(gates) - 1) WHERE gates[i][1] = 'XOR' AND xy[i][0] AND xy[i][1]
     AND NOT gates[i][0] IN ['x00', 'y00']
     AND size([h IN gates WHERE h[1] = 'XOR' AND (h[0] = gates[i][3] OR h[2] = gates[i][3])]) = 0 | gates[i][3]] +
  [g IN gates WHERE g[1] = 'AND' AND NOT g[0] IN ['x00', 'y00']
     AND size([h IN gates WHERE h[1] = 'OR' AND (h[0] = g[3] OR h[2] = g[3])]) = 0 | g[3]])
RETURN string.join(coll.sort(bad), ',') AS part2;
