// Advent of Code 2026 - Day 9: Peaceful Parlor
// https://adventofcode.com/2026/day/9
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: a 6x6 board (part 1 = 290521, part 2 = 662985). Example 2: a 3x3 ring (part 1 = part 2 = 50104).
// Example 3: a 10x10 board (part 1 = 1853455, part 2 = 2663193). Example 4: example 1 after part 1's deductions
// (part 1 = 290521, part 2 = 662985).
// Variants: day09.graph.cypher (tiles as nodes, candidates updated from their 4 neighbours),
// day09.labels.cypher (the same with the mixed-label-syntax and coll-has previews).

// part 1: constraint propagation. Every tile that is not an obstruction holds the set of shapes it can still be (a
// damaged one starts with all six). A shape survives only if, in each of the 4 directions, its neighbour can agree:
// if the shape connects that way, the neighbour must still have a shape connecting back; if not, the neighbour must
// still have one that doesn't (an obstruction or the board edge never connects). Rounds repeat until nothing changes,
// and a tile left with one shape is deduced. This is exactly the deduction the examples use: trying shapes out (a
// deeper search) would deduce more than example 3's answer counts.
// A set of shapes is a 6-bit number (| - F 7 L J = 1 2 4 8 16 32), 64 means "no trace" (obstruction or outside).
// Two tables are built once: AND of two sets, and, per direction and neighbour set, the shapes it allows.
LET rows = [l IN split($data, '\n') WHERE l <> '']
LET h = size(rows)
LET w = size(rows[0])
LET n = h * w
LET shapes = ['|', '-', 'F', '7', 'L', 'J']
LET bit = [1, 2, 4, 8, 16, 32]
LET cost = [2, 3, 5, 7, 11, 13]
// directions N E S W; connects[k] = the directions shape k connects to
LET connects = [[0, 2], [1, 3], [1, 2], [2, 3], [0, 1], [0, 3]]
LET cells = reduce(acc = [], r IN rows | acc + split(r, ''))
LET start = [ch IN cells | CASE ch WHEN '.' THEN 63 WHEN '#' THEN 64 ELSE bit[coll.indexOf(shapes, ch)] END] + [64]
LET andTable = [x IN range(0, 64 * 64 - 1) |
  reduce(s = 0, k IN range(0, 5) | s + CASE WHEN (x / 64) / bit[k] % 2 = 1 AND (x % 64) / bit[k] % 2 = 1 THEN bit[k] ELSE 0 END)]
// allows[d * 65 + m]: the shapes a tile may keep given that its neighbour in direction d has the set m
LET allows = [x IN range(0, 4 * 65 - 1) |
  reduce(r = null, d IN [x / 65] | reduce(r2 = null, m IN [x % 65] |
    reduce(r3 = null, back IN [(d + 2) % 4] |
      reduce(s = 0, k IN range(0, 5) |
        s + CASE WHEN CASE WHEN d IN connects[k]
                           THEN m < 64 AND any(j IN range(0, 5) WHERE m / bit[j] % 2 = 1 AND back IN connects[j])
                           ELSE m = 64 OR any(j IN range(0, 5) WHERE m / bit[j] % 2 = 1 AND NOT back IN connects[j]) END
                 THEN bit[k] ELSE 0 END))))]
LET neighbours = [i IN range(0, n - 1) |
  [CASE WHEN i / w = 0 THEN n ELSE i - w END, CASE WHEN i % w = w - 1 THEN n ELSE i + 1 END,
   CASE WHEN i / w = h - 1 THEN n ELSE i + w END, CASE WHEN i % w = 0 THEN n ELSE i - 1 END]]
// the state is the list of sets plus a last element: 1 while the previous round changed something
LET final = reduce(s = start + [1], round IN range(1, n) |
  CASE WHEN s[-1] = 0 THEN s ELSE
    reduce(z = null, next IN [[i IN range(0, n - 1) |
      CASE WHEN s[i] = 64 THEN 64 ELSE
        reduce(m = s[i], d IN range(0, 3) | andTable[m * 64 + allows[d * 65 + s[neighbours[i][d]]] % 64])
      END] + [64]] |
      next + [CASE WHEN next = s[0..-1] THEN 0 ELSE 1 END])
  END)
RETURN reduce(t = 0, i IN range(0, n - 1) |
  t + CASE WHEN final[i] IN bit THEN cost[coll.indexOf(bit, final[i])] * (1 + i / w + 1000 * (i % w)) ELSE 0 END) AS part1;

// part 2: every trace belongs to one closed loop. Work on the edges between neighbouring tiles: 1 connected, 0 not,
// -1 unknown (stored per tile and direction, 4 per tile; both sides of an edge always agree). Two rules:
// - degree: a trace has exactly 2 connections, so a tile with 2 connections drops its unknown edges, and a tile with
//   exactly 2 possible edges left takes them both;
// - no early loop: an unknown edge joining the two ends of the same partial path would close a loop that misses
//   other traces, so it is not connected.
// The degree rule runs alone while it makes progress (a cheap round). When it stalls, the loop rule needs the far end
// of every partial path, and paths can be ~19,000 tiles long: pointer doubling on half-edges. Half-edge (tile, d)
// continues as the half-edge leaving the next tile by its other connection; 15 rounds of "jump to where my target
// jumps" reach 2^15 steps ahead, so every path end finds its partner. On this input: 74 degree rounds, 6 doublings.
LET rows = [l IN split($data, '\n') WHERE l <> '']
LET h = size(rows)
LET w = size(rows[0])
LET n = h * w
LET shapes = ['|', '-', 'F', '7', 'L', 'J']
LET cost = [2, 3, 5, 7, 11, 13]
// directions N E S W; connects[k] = the 2 directions of shape k
LET connects = [[0, 2], [1, 3], [1, 2], [2, 3], [0, 1], [0, 3]]
LET cells = reduce(acc = [], r IN rows | acc + split(r, ''))
LET traces = size([ch IN cells WHERE ch <> '#'])
// next[i * 4 + d]: the tile next to i in direction d (-1: outside or an obstruction)
LET next = [x IN range(0, 4 * n - 1) |
  reduce(r = null, i IN [x / 4] | reduce(r2 = null, d IN [x % 4] |
    reduce(r3 = null, j IN [CASE d WHEN 0 THEN CASE WHEN i / w = 0 THEN -1 ELSE i - w END
                                  WHEN 1 THEN CASE WHEN i % w = w - 1 THEN -1 ELSE i + 1 END
                                  WHEN 2 THEN CASE WHEN i / w = h - 1 THEN -1 ELSE i + w END
                                  ELSE CASE WHEN i % w = 0 THEN -1 ELSE i - 1 END END] |
      CASE WHEN cells[i] = '#' OR j = -1 THEN -1 WHEN cells[j] = '#' THEN -1 ELSE j END)))]
// a known shape fixes its 4 edges, seen from both sides
LET start = [x IN range(0, 4 * n - 1) |
  CASE WHEN next[x] = -1 THEN 0
       WHEN cells[x / 4] <> '.' THEN CASE WHEN x % 4 IN connects[coll.indexOf(shapes, cells[x / 4])] THEN 1 ELSE 0 END
       WHEN cells[next[x]] <> '.' THEN CASE WHEN (x % 4 + 2) % 4 IN connects[coll.indexOf(shapes, cells[next[x]])] THEN 1 ELSE 0 END
       ELSE -1 END]
// one step: a degree round; if it changes nothing, a loop-rule pass; the last element is 1 while steps change things
LET final = reduce(s = start + [1], step IN range(1, 10000) |
  CASE WHEN s[-1] = 0 THEN s ELSE
    reduce(z = null, deg IN [[i IN range(0, n - 1) |
        [size([d IN range(0, 3) WHERE s[i * 4 + d] = 1]), size([d IN range(0, 3) WHERE s[i * 4 + d] = -1])]]] |
      reduce(z2 = null, byDegree IN [[x IN range(0, 4 * n - 1) |
          CASE WHEN s[x] <> -1 THEN s[x] ELSE
            reduce(r = null, a IN [deg[x / 4]] | reduce(r2 = null, b IN [deg[next[x]]] |
              CASE WHEN a[0] = 2 OR b[0] = 2 THEN 0 WHEN a[0] + a[1] = 2 OR b[0] + b[1] = 2 THEN 1 ELSE -1 END))
          END]] |
        CASE WHEN byDegree <> s[0..-1] THEN byDegree + [1] ELSE
          // loop rule: successor of each connected half-edge, then 15 doublings
          reduce(z3 = null, jump IN [reduce(j = [x IN range(0, 4 * n - 1) |
                CASE WHEN s[x] <> 1 THEN x ELSE
                  reduce(r = null, y IN [next[x]] |
                    coalesce(head([d IN range(0, 3) WHERE d <> (x % 4 + 2) % 4 AND s[y * 4 + d] = 1 | y * 4 + d]), x))
                END], k IN range(1, 15) | [x IN range(0, 4 * n - 1) | j[j[x]]])] |
            reduce(z4 = null, closing IN [size([x IN s[0..-1] WHERE x = 1]) / 2 + 1 = traces] |
              reduce(z5 = null, byLoop IN [[x IN range(0, 4 * n - 1) |
                  CASE WHEN s[x] <> -1 OR closing THEN s[x] ELSE
                    // x joins tile i to tile y: both must be path ends (one connection each) of the same path
                    reduce(r = null, i IN [x / 4] | reduce(r2 = null, y IN [next[x]] |
                      CASE WHEN deg[i][0] = 1 AND deg[y][0] = 1
                                AND reduce(e = null, d IN [head([d IN range(0, 3) WHERE s[i * 4 + d] = 1])] |
                                      next[jump[i * 4 + d]]) = y
                           THEN 0 ELSE -1 END))
                  END]] |
                byLoop + [CASE WHEN byLoop = s[0..-1] THEN 0 ELSE 1 END])))
        END))
  END)
RETURN reduce(t = 0, i IN range(0, n - 1) |
  t + CASE WHEN cells[i] = '#' THEN 0 ELSE
    reduce(r = 0, k IN range(0, 5) |
      r + CASE WHEN final[i * 4 + connects[k][0]] = 1 AND final[i * 4 + connects[k][1]] = 1
               THEN cost[k] * (1 + i / w + 1000 * (i % w)) ELSE 0 END) END) AS part2;
