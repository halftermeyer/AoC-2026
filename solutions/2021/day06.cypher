// Advent of Code 2021 - Day 6: Lanternfish  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/6
// (the original set ':param num_generation => 256' and had no final query; here part 1 runs 80
//  generations, reads the total, then 176 more for part 2)

CREATE CONSTRAINT aggFish IF NOT EXISTS
FOR (n:AggregatedLanternFish)
REQUIRE n.timerBin IS UNIQUE;

MATCH (n) DETACH DELETE n;

// create a flow-like graph
// A node is a timer bin
// It points at timer bins to which
// it spill each generation

// creating bins
UNWIND range(0, 8) AS bin
CREATE (:AggregatedLanternFish {timerBin: bin, number: 0});

// creating one-day less before reproduction links
// (original quirk kept: 'CASE bin WHEN -1' compares the node itself to -1, so it is always the ELSE branch)
MATCH (bin:AggregatedLanternFish)
MATCH (next:AggregatedLanternFish {timerBin: CASE bin WHEN -1 THEN 6 ELSE bin.timerBin - 1 END})
CREATE (bin)-[:ADDS_ONE_TO]->(next);

// creating reproduction links
UNWIND [6, 8] AS nextBin
MATCH (binZero:AggregatedLanternFish {timerBin:0})
MATCH (next:AggregatedLanternFish {timerBin: nextBin})
CREATE (binZero)-[:ADDS_ONE_TO]->(next);

// initial effective for each bin
CYPHER 25
WITH split($data, ',') AS line
WITH [x IN line | toInteger(x)] as dayss
UNWIND dayss AS days
MATCH (bin:AggregatedLanternFish {timerBin:days})
SET bin.number = bin.number + 1;

// iterate over generations
// (apoc.periodic.iterate {batchSize: 1} -> CALL IN TRANSACTIONS OF 1 ROW)
CYPHER 25
UNWIND range(1, 80) AS generation
CALL (generation) {
  // bufferize to out-link
  CALL () {MATCH (l:AggregatedLanternFish)-[buffer:ADDS_ONE_TO]->() SET buffer.number = l.number}
  // read from in-links
  CALL () {MATCH ()-[buffer:ADDS_ONE_TO]->(next:AggregatedLanternFish)
  WITH sum(buffer.number) as number, next
  SET next.number = number}
} IN TRANSACTIONS OF 1 ROW;

MATCH (n:AggregatedLanternFish) RETURN sum(n.number) AS part1;

CYPHER 25
UNWIND range(81, 256) AS generation
CALL (generation) {
  CALL () {MATCH (l:AggregatedLanternFish)-[buffer:ADDS_ONE_TO]->() SET buffer.number = l.number}
  CALL () {MATCH ()-[buffer:ADDS_ONE_TO]->(next:AggregatedLanternFish)
  WITH sum(buffer.number) as number, next
  SET next.number = number}
} IN TRANSACTIONS OF 1 ROW;

MATCH (n:AggregatedLanternFish) RETURN sum(n.number) AS part2;
