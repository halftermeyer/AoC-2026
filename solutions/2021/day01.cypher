// Advent of Code 2021 - Day 1: Sonar Sweep  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/1

// part 1 (apoc.coll.pairs -> list comprehension, apoc.coll.occurrences -> size of a filtered list)
CYPHER 25
WITH [l IN split($data, '\n') | toInteger(l)] AS vals
WITH [i IN range(0, size(vals) - 1) | [vals[i], vals[i + 1]]] AS pairs
RETURN size([pair IN pairs WHERE pair[0] < pair[1]]) AS part1;

// part 2

// CREATE INDEX FOR MERGE
CREATE INDEX meas_id IF NOT EXISTS FOR (m:Measurement) ON (m.id);

// CREATE CHAINED LIST OF MEASUREMENT AS A GRAPH
// (LOAD CSV + linenumber() -> split($data) + index; apoc.coll.pairs -> list comprehension)
CYPHER 25
WITH split($data, '\n') AS lines
UNWIND range(0, size(lines) - 1) AS ix
WITH ix + 1 AS number, toInteger(lines[ix]) AS val
WITH {id: "meas_" + number, depth: val} AS record
WITH collect(record) AS records
WITH [i IN range(0, size(records) - 1) | [records[i], records[i + 1]]] AS pairs
UNWIND pairs AS pair
WITH pair WHERE pair[1].depth IS NOT NULL
MERGE (first:Measurement {id: pair[0].id})
    ON CREATE SET first.depth = pair[0].depth
MERGE (second:Measurement {id: pair[1].id})
    ON CREATE SET second.depth = pair[1].depth
MERGE (first)-[:NEXT]->(second);

// COUNT MATCHING SLIDING WINDOWS PAIRS
MATCH (first)-[:NEXT]->(second)-[:NEXT]->(third)-[:NEXT]->(fourth)
WHERE first.depth < fourth.depth
RETURN count(*) AS part2;
