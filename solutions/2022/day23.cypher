// Advent of Code 2022 - Day 23: Unstable Diffusion
// https://adventofcode.com/2022/day/23
// Rewrite (2025 style): the original keeps Elve nodes on Position nodes and runs each round as a runMany script;
// on Relate it hit the CREATE/MERGE batch bug and the nested-evaluation budget, and once fixed needed ~15 min.
// Here the elves are a list of rows (row index = y + $margin), each row the list of the elves' x: an occupancy
// test is `x IN rows[y]`. A round is one expression: every elf's proposal (0 N, 1 S, 2 W, 3 E, -1 stay) from its
// 8 neighbours and the round's direction order, then its move. Two elves can only propose the same cell from
// opposite sides (any other pair would see each other), so a proposal is cancelled iff the elf two cells away
// in that direction proposes the opposite direction. The new rows are rebuilt from the moves of rows y-1..y+1.
// reduce runs the rounds; part 1 is the empty-ground count after round 10, part 2 the first round with no move.
// @params {margin: 150, rounds: 2000}
// @example-params {margin: 20, rounds: 100}

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l <> '']
LET hh = size(lines) + 2 * $margin
LET rows0 = [y IN range(0, hh - 1) |
  CASE WHEN $margin <= y < $margin + size(lines)
       THEN [x IN range(0, size(lines[y - $margin]) - 1) WHERE substring(lines[y - $margin], x, 1) = '#']
       ELSE [] END]
LET dxs = [0, 0, -1, 1]
LET dys = [-1, 1, 0, 0]
LET opp = [1, 0, 3, 2]
LET orders = [[0, 1, 2, 3], [1, 2, 3, 0], [2, 3, 0, 1], [3, 0, 1, 2]]
LET res = reduce(s = {rows: rows0, round: 0, done: false, p1: null}, _ IN range(1, $rounds) |
  CASE WHEN s.done THEN s ELSE
  head([props IN [[y IN range(0, hh - 1) |
    CASE WHEN y = 0 OR y = hh - 1 THEN [] ELSE
    [x IN s.rows[y] |
      head([o IN [[x - 1 IN s.rows[y - 1], x IN s.rows[y - 1], x + 1 IN s.rows[y - 1],
                   x - 1 IN s.rows[y], x + 1 IN s.rows[y],
                   x - 1 IN s.rows[y + 1], x IN s.rows[y + 1], x + 1 IN s.rows[y + 1]]] |
        CASE WHEN NOT (o[0] OR o[1] OR o[2] OR o[3] OR o[4] OR o[5] OR o[6] OR o[7]) THEN -1
        ELSE coalesce(head([d IN orders[s.round % 4] WHERE
          CASE d WHEN 0 THEN NOT (o[0] OR o[1] OR o[2]) WHEN 1 THEN NOT (o[5] OR o[6] OR o[7])
                 WHEN 2 THEN NOT (o[0] OR o[3] OR o[5]) ELSE NOT (o[2] OR o[4] OR o[7]) END]), -1) END])]
    END]] |
  head([moves IN [[y IN range(0, hh - 1) |
    [i IN range(0, size(s.rows[y]) - 1) |
      head([v IN [[s.rows[y][i], props[y][i]]] |
        CASE WHEN v[1] < 0 THEN [v[0], y, false] ELSE
        head([q IN [[v[0] + 2 * dxs[v[1]], y + 2 * dys[v[1]]]] |
          CASE WHEN q[0] IN s.rows[q[1]] AND props[q[1]][coll.indexOf(s.rows[q[1]], q[0])] = opp[v[1]]
               THEN [v[0], y, false]
               ELSE [v[0] + dxs[v[1]], y + dys[v[1]], true] END]) END])]]] |
  head([nr IN [[y IN range(0, hh - 1) |
    CASE WHEN y = 0 OR y = hh - 1 THEN [] ELSE
    [m IN moves[y - 1] + moves[y] + moves[y + 1] WHERE m[1] = y | m[0]] END]] |
  {rows: nr, round: s.round + 1,
   done: none(y IN range(0, hh - 1) WHERE any(m IN moves[y] WHERE m[2])),
   p1: CASE WHEN s.round + 1 = 10 THEN
         head([ys IN [[y IN range(0, hh - 1) WHERE size(nr[y]) > 0]] |
           (coll.max(ys) - coll.min(ys) + 1) * (coll.max(coll.flatten(nr)) - coll.min(coll.flatten(nr)) + 1)
           - size(coll.flatten(nr))])
       ELSE s.p1 END}])])])
  END)
RETURN res.p1 AS part1, res.round AS part2;
