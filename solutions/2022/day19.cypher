// Advent of Code 2022 - Day 19: Not Enough Minerals
// https://adventofcode.com/2022/day/19
// Rewrite (2025 style): the original expands every (minute, stock, robots) State node minute by minute with a
// MERGE to deduplicate (~150k ten-property nodes per round: killed at 1.5 GB on Relate, quadratic MERGE in part 2).
// Here a state is a list [minute, ore, clay, obsidian, oreBots, clayBots, obsidianBots, geodes at the end] and a
// move is "the next robot to build" (waiting as long as needed), so a generation is one more robot. A geode robot
// adds its whole future output at once. Pruning: never more ore/clay/obsidian robots than any recipe can spend
// per minute, no robot too late to matter, and drop a state whose optimistic bound cannot beat the best total
// seen so far (the bound ignores ore and clay: each minute, a geode robot if the obsidian allows, else an
// obsidian robot). Generations are folded with reduce, one blueprint per CALL.
// Note: candidates are filtered for null before the bound is computed, because Relate evaluates both sides of
// AND (`st IS NOT NULL AND range(st[0], ...)` fails on null): see relate-feedback/findings/rewrites.md.

// part 1: 24 minutes, all blueprints
CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
LET tt = 24
WITH [w IN split(replace(replace(line, ':', ''), '.', ''), ' ') WHERE w =~ '\\d+' | toInteger(w)] AS n, tt
CALL (n, tt) {
  LET cost = [[n[1], 0, 0], [n[2], 0, 0], [n[3], n[4], 0], [n[5], 0, n[6]]]
  LET cap = [coll.max([n[1], n[2], n[3], n[5]]), n[4], n[6], 1000]
  LET deadline = [tt - 3, tt - 5, tt - 3, tt - 1]
  RETURN reduce(s = {states: [[0, 0, 0, 0, 1, 0, 0, 0]], best: 0}, g IN range(1, tt) |
    head([nx IN [coll.distinct([x IN coll.flatten([st IN s.states | [i IN range(0, 3) WHERE st[4 + i] < cap[i] |
        head([w IN [coll.max([j IN range(0, 2) |
            CASE WHEN cost[i][j] <= st[1 + j] THEN 0 WHEN st[4 + j] = 0 THEN 1000
                 ELSE (cost[i][j] - st[1 + j] + st[4 + j] - 1) / st[4 + j] END])] |
          CASE WHEN st[0] + w + 1 > deadline[i] THEN null ELSE
          [st[0] + w + 1,
           st[1] + st[4] * (w + 1) - cost[i][0], st[2] + st[5] * (w + 1) - cost[i][1], st[3] + st[6] * (w + 1) - cost[i][2],
           st[4] + CASE i WHEN 0 THEN 1 ELSE 0 END, st[5] + CASE i WHEN 1 THEN 1 ELSE 0 END,
           st[6] + CASE i WHEN 2 THEN 1 ELSE 0 END,
           st[7] + CASE i WHEN 3 THEN tt - (st[0] + w + 1) ELSE 0 END] END])]]) WHERE x IS NOT NULL])] |
      head([b IN [coll.max([s.best] + [st IN nx | st[7]])] |
        {best: b, states: [st IN nx WHERE st[7] + reduce(u = [st[3], st[6], 0], m IN range(st[0] + 1, tt) |
          CASE WHEN u[0] >= n[6] THEN [u[0] - n[6] + u[1], u[1], u[2] + tt - m] ELSE [u[0] + u[1], u[1] + 1, u[2]] END)[2] > b]}])])).best AS best
}
RETURN sum(n[0] * best) AS part1;

// part 2: 32 minutes, the first three blueprints
CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''][0..3] AS line
LET tt = 32
WITH [w IN split(replace(replace(line, ':', ''), '.', ''), ' ') WHERE w =~ '\\d+' | toInteger(w)] AS n, tt
CALL (n, tt) {
  LET cost = [[n[1], 0, 0], [n[2], 0, 0], [n[3], n[4], 0], [n[5], 0, n[6]]]
  LET cap = [coll.max([n[1], n[2], n[3], n[5]]), n[4], n[6], 1000]
  LET deadline = [tt - 3, tt - 5, tt - 3, tt - 1]
  RETURN reduce(s = {states: [[0, 0, 0, 0, 1, 0, 0, 0]], best: 0}, g IN range(1, tt) |
    head([nx IN [coll.distinct([x IN coll.flatten([st IN s.states | [i IN range(0, 3) WHERE st[4 + i] < cap[i] |
        head([w IN [coll.max([j IN range(0, 2) |
            CASE WHEN cost[i][j] <= st[1 + j] THEN 0 WHEN st[4 + j] = 0 THEN 1000
                 ELSE (cost[i][j] - st[1 + j] + st[4 + j] - 1) / st[4 + j] END])] |
          CASE WHEN st[0] + w + 1 > deadline[i] THEN null ELSE
          [st[0] + w + 1,
           st[1] + st[4] * (w + 1) - cost[i][0], st[2] + st[5] * (w + 1) - cost[i][1], st[3] + st[6] * (w + 1) - cost[i][2],
           st[4] + CASE i WHEN 0 THEN 1 ELSE 0 END, st[5] + CASE i WHEN 1 THEN 1 ELSE 0 END,
           st[6] + CASE i WHEN 2 THEN 1 ELSE 0 END,
           st[7] + CASE i WHEN 3 THEN tt - (st[0] + w + 1) ELSE 0 END] END])]]) WHERE x IS NOT NULL])] |
      head([b IN [coll.max([s.best] + [st IN nx | st[7]])] |
        {best: b, states: [st IN nx WHERE st[7] + reduce(u = [st[3], st[6], 0], m IN range(st[0] + 1, tt) |
          CASE WHEN u[0] >= n[6] THEN [u[0] - n[6] + u[1], u[1], u[2] + tt - m] ELSE [u[0] + u[1], u[1] + 1, u[2]] END)[2] > b]}])])).best AS best
}
RETURN reduce(p = 1, b IN collect(best) | p * b) AS part2;
