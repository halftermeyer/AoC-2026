// Advent of Code 2020 - Day 15: Rambunctious Recitation
// https://adventofcode.com/2020/day/15
// $data = puzzle input. Statements end with ';' at end of line.
// Example "0,3,6": part 1 = 436, part 2 = 175594.
// @params {turns1: 2020, turns2: 30000000}
// @example-params {turns1: 2020, turns2: 30000000}
//
// NOT IN APP: part 1 runs on both engines; part 2 (30,000,000 turns) cannot fit Relate's limits.
// The game needs a "last turn spoken" table indexed by number, read and written once per turn. In Cypher that
// table is either an immutable list (each update copies it: 30M turns x up to 30M entries), a 30M-element list
// (past the 256 MB single-value limit), or nodes/properties (~3.6M distinct numbers x ~1.2 KB per node = ~4 GB,
// and 30M lookups+writes, far past the 1,000,000 nested-evaluation budget per statement). Measured scaling of
// this list version (native): see relate-feedback/findings/new-2020-b.md.

CYPHER 25
LET starts = [x IN split(trim($data), ',') | toInteger(x)]
LET k = size(starts)
LET games = [N IN [$turns1, $turns2] |
  // state [number spoken at turn t, last[n] = last turn n was spoken before (0 = never)]
  reduce(s = [starts[-1], [n IN range(0, N - 1) |
                CASE WHEN n IN starts[..-1] THEN coll.indexOf(starts, n) + 1 ELSE 0 END]],
         t IN range(k, N - 1) |
    [CASE WHEN s[1][s[0]] = 0 THEN 0 ELSE t - s[1][s[0]] END,
     s[1][..s[0]] + [t] + s[1][s[0] + 1..]])[0]]
RETURN games[0] AS part1, games[1] AS part2;
