// Advent of Code 2022 - Day 16: Proboscidea Volcanium  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/16
// Port: LOAD CSV FIELDTERMINATOR ";" -> split($data, '\n') + split(line, ';');
// apoc.periodic.iterate(MATCH (n), DETACH DELETE n) and apoc.periodic.iterate(..., {batchSize: 1000})
// -> CALL {...} IN TRANSACTIONS; GDS projection + gds.alpha.allShortestPaths.stream (all durations 1)
// -> MATCH SHORTEST 1 per (src, tgt) pair; apoc.periodic.commit -> fixed-point loop; apoc.coll.max -> coll.max.
// Part 2's hard-coded pruning threshold (1150, tuned for the real input) is $threshold (0 for the example).
// The original part 2 ended with `RETURN pressure LIMIT 1 AS part2` (not valid Cypher): written `AS part2 LIMIT 1`.
// @params {threshold: 1150}
// @example-params {threshold: 0}

// ===================== PART 1 =====================
CREATE CONSTRAINT valve_name
IF NOT EXISTS
FOR (v:Valve) REQUIRE (v.name) IS NODE KEY;

MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 10000 ROWS;

// parse
CYPHER 25
UNWIND split($data, '\n') AS line
WITH split(line, ';') AS line
WITH replace(replace(line[0],"Valve ", ""), " has flow rate=", ",") AS line_1, line
WITH split(line_1, ',') AS line_1, line
WITH line_1, replace(line[1]," tunnels lead to valves ", "") AS line_2
WITH line_1, replace(line_2," tunnel leads to valve ", "") AS line_2
WITH line_1, replace(line_2," ", "") AS line_2
WITH line_1, split(line_2,",") AS line_2
WITH line_1[0] AS valve, toInteger(line_1[1]) AS flowRate, line_2 AS tunnels_to
MERGE (vc:Valve {name:valve})
    SET vc.flowRate = 0
MERGE (vo:Valve:Open {name:valve+"_open"})
    SET vo.flowRate = flowRate
MERGE (vc)-[:OPEN {duration: 1, flowRate: flowRate, valve: valve}]->(vo)
FOREACH (adjv IN tunnels_to |
    MERGE (av:Valve {name:adjv})
    CREATE (vc)-[:TUNNEL {duration: 1}]->(av)
    CREATE (vo)-[:TUNNEL {duration: 1}]->(av));

MATCH (v:Valve {name: "AA"})
SET v:Init;

MATCH (v:Valve:Open WHERE v.flowRate = 0)
DETACH DELETE v;

// gds.graph.project + gds.alpha.allShortestPaths.stream (every duration is 1) -> SHORTEST 1 per pair
CYPHER 25
MATCH (src:Valve), (tgt:Valve)
WHERE src <> tgt
MATCH p = SHORTEST 1 (src)-[:TUNNEL|OPEN]->{1,500}(tgt)
WITH src, tgt, length(p) AS distance
MERGE (src)-[:DIRECT {duration:toInteger(distance)}]->(tgt);

MATCH (v:Valve&!(Init|Open)) DETACH DELETE v;

MATCH (init:Init)
CREATE (me:Unprocessed:Me {left:30, pressure:0, seen:[init.name]})
CREATE (me)-[:AT]->(init);

///// END OF SETUP
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (me:Unprocessed)
  REMOVE me:Unprocessed
  WITH me, me.pressure/(31-me.left) AS avg_pressure
  ORDER BY avg_pressure DESC LIMIT 1000
  WITH me
  MATCH (me)-[:AT]->(v:Valve)
  MATCH (v)-[r:DIRECT]->(other_v:Valve)
  WHERE NOT other_v.name IN me.seen
  AND me.left-r.duration >=0
  CREATE (new_me:Me:Unprocessed
    {
      left: me.left-r.duration,
      pressure: me.pressure + (me.left-r.duration) * other_v.flowRate,
      seen: me.seen + other_v.name
    })
  CREATE (new_me)-[:AT]->(other_v)
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (n:Me)
WITH n, size(n.seen) AS seen, n.pressure AS pressure
ORDER BY pressure DESC LIMIT 1
RETURN pressure AS part1;

// ===================== PART 2 =====================
CREATE INDEX IF NOT EXISTS FOR (m:Me) ON (m.pressure);

MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 10000 ROWS;

// parse
CYPHER 25
UNWIND split($data, '\n') AS line
WITH split(line, ';') AS line
WITH replace(replace(line[0],"Valve ", ""), " has flow rate=", ",") AS line_1, line
WITH split(line_1, ',') AS line_1, line
WITH line_1, replace(line[1]," tunnels lead to valves ", "") AS line_2
WITH line_1, replace(line_2," tunnel leads to valve ", "") AS line_2
WITH line_1, replace(line_2," ", "") AS line_2
WITH line_1, split(line_2,",") AS line_2
WITH line_1[0] AS valve, toInteger(line_1[1]) AS flowRate, line_2 AS tunnels_to
MERGE (vc:Valve {name:valve})
    SET vc.flowRate = 0
MERGE (vo:Valve:Open {name:valve+"_open"})
    SET vo.flowRate = flowRate
MERGE (vc)-[:OPEN {duration: 1, flowRate: flowRate, valve: valve}]->(vo)
FOREACH (adjv IN tunnels_to |
    MERGE (av:Valve {name:adjv})
    CREATE (vc)-[:TUNNEL {duration: 1}]->(av)
    CREATE (vo)-[:TUNNEL {duration: 1}]->(av));

MATCH (v:Valve {name: "AA"})
SET v:Init;

MATCH (v:Valve:Open WHERE v.flowRate = 0)
DETACH DELETE v;

// gds.graph.project + gds.alpha.allShortestPaths.stream (every duration is 1) -> SHORTEST 1 per pair
CYPHER 25
MATCH (src:Valve), (tgt:Valve)
WHERE src <> tgt
MATCH p = SHORTEST 1 (src)-[:TUNNEL|OPEN]->{1,500}(tgt)
WITH src, tgt, length(p) AS distance
MERGE (src)-[:DIRECT {duration:toInteger(distance)}]->(tgt);

MATCH (v:Valve&!(Init|Open)) DETACH DELETE v;

MATCH (init:Init)
CREATE (me:Unprocessed:Me {left:26, pressure:0, seen:[init.name]})
CREATE (me)-[:AT]->(init);

///// END OF SETUP
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (me:Unprocessed)
  REMOVE me:Unprocessed
  //WITH me, me.pressure/(27-me.left) AS avg_pressure
  //ORDER BY avg_pressure DESC LIMIT 30000
  WITH me
  MATCH (me)-[:AT]->(v:Valve)
  MATCH (v)-[r:DIRECT]->(other_v:Valve)
  WHERE NOT other_v.name IN me.seen
  AND me.left-r.duration >=0
  CREATE (new_me:Me:Unprocessed
    {
      left: me.left-r.duration,
      pressure: me.pressure + (me.left-r.duration) * other_v.flowRate,
      seen: me.seen + other_v.name
    })
  CREATE (me)-[:SPAWNS]->(new_me)
  CREATE (new_me)-[:AT]->(other_v)
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
MATCH (me:Me)
UNWIND me.seen AS seen
WITH me, seen
ORDER BY seen
WITH me, collect(seen) AS v_set, me.pressure AS pressure
CALL (v_set, pressure) {
  MERGE (c:Combination {valves: v_set})
      ON CREATE SET c.pressure = pressure
      ON MATCH SET c.pressure = coll.max([c.pressure, pressure])
} IN TRANSACTIONS OF 1000 ROWS;

MATCH (c1:Combination WHERE c1.pressure > $threshold),(c2:Combination WHERE c2.pressure > $threshold)
WHERE none(v IN c1.valves[1..] WHERE v IN c2.valves)
WITH c1.pressure + c2.pressure AS pressure
ORDER BY pressure DESC
RETURN pressure AS part2 LIMIT 1;
