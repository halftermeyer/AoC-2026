// Advent of Code 2024 - Day 21: Keypad Conundrum
// https://adventofcode.com/2024/day/21
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: memoised costs per (key pair, depth). Directional keys are 0 '^', 1 'A', 2 '<', 3 'v', 4 '>'.
// T_k[a * 5 + b] = presses on your keypad to move the arm of the k-th directional robot from a to b and press
// it; T_0 = 1 everywhere (you press directly). A move is either horizontal-then-vertical or the other way round
// (when that corner is not the gap); its cost under T_k is the sum of T_(k-1) over the pairs of 'A' + moves +
// 'A'. The reduce over depths keeps only the 25-entry table. The door code's cost uses the same rule on the
// numeric keypad with T_2 (part 1) or T_25 (part 2).

CYPHER 25
LET codes = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET DP = [[0, 1], [0, 2], [1, 0], [1, 1], [1, 2]]
LET NP = [[3, 1], [2, 0], [2, 1], [2, 2], [1, 0], [1, 1], [1, 2], [0, 0], [0, 1], [0, 2], [3, 2]]
UNWIND [2, 25] AS n
LET T = reduce(T = [x IN range(0, 24) | 1], k IN range(1, n) | [ab IN range(0, 24) |
  head([p IN [[DP[ab / 5], DP[ab % 5]]] |
    head([hv IN [[[i IN range(1, abs(p[1][1] - p[0][1])) | CASE WHEN p[1][1] > p[0][1] THEN 4 ELSE 2 END],
                  [i IN range(1, abs(p[1][0] - p[0][0])) | CASE WHEN p[1][0] > p[0][0] THEN 3 ELSE 0 END]]] |
      coll.min([s IN CASE WHEN [p[0][0], p[1][1]] <> [0, 0] THEN [hv[0] + hv[1]] ELSE [] END +
                     CASE WHEN [p[1][0], p[0][1]] <> [0, 0] THEN [hv[1] + hv[0]] ELSE [] END |
        reduce(c = 0, i IN range(0, size(s)) | c + T[([1] + s)[i] * 5 + (s + [1])[i]])])])])])
UNWIND codes AS code
LET keys = [10] + [ch IN split(code, '') | CASE ch WHEN 'A' THEN 10 ELSE toInteger(ch) END]
LET len = reduce(tot = 0, j IN range(0, size(keys) - 2) | tot +
  head([p IN [[NP[keys[j]], NP[keys[j + 1]]]] |
    head([hv IN [[[i IN range(1, abs(p[1][1] - p[0][1])) | CASE WHEN p[1][1] > p[0][1] THEN 4 ELSE 2 END],
                  [i IN range(1, abs(p[1][0] - p[0][0])) | CASE WHEN p[1][0] > p[0][0] THEN 3 ELSE 0 END]]] |
      coll.min([s IN CASE WHEN [p[0][0], p[1][1]] <> [3, 0] THEN [hv[0] + hv[1]] ELSE [] END +
                     CASE WHEN [p[1][0], p[0][1]] <> [3, 0] THEN [hv[1] + hv[0]] ELSE [] END |
        reduce(c = 0, i IN range(0, size(s)) | c + T[([1] + s)[i] * 5 + (s + [1])[i]])])])]))
WITH n, sum(len * toInteger(replace(code, 'A', ''))) AS total
WITH collect([n, total]) AS res
RETURN [r IN res WHERE r[0] = 2][0][1] AS part1, [r IN res WHERE r[0] = 25][0][1] AS part2;
