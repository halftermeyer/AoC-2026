// Advent of Code 2021 - Day 2: Dive!  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/2

// part 1 (LOAD CSV FIELDTERMINATOR ' ' -> split; apoc.map.fromPairs -> map comprehension)
CYPHER 25
UNWIND split($data, '\n') AS l
WITH split(l, ' ') AS line
WITH line[0] AS dir, toInteger(line[1]) AS units
WITH dir, sum(units) AS sum
WITH collect([dir, sum]) AS pairs
WITH {p IN pairs | p[0]: p[1]} AS map
RETURN (map.down - map.up) * map.forward AS part1;

// part 2

CREATE INDEX command_id IF NOT EXISTS FOR (c:Command) ON (c.id);

// Let's clean
MATCH (n) DETACH DELETE n;

// Construct a path graph with commands
// (apoc.coll.pairs / apoc.coll.zip -> list comprehensions)
CYPHER 25
UNWIND split($data, '\n') AS l
WITH split(l, ' ') AS line
WITH line[0] AS dir, toInteger(line[1]) AS units
WITH collect([dir, units]) AS cmds
WITH [i IN range(0, size(cmds) - 1) | [cmds[i], cmds[i + 1]]] AS pairs
WITH pairs, size(pairs) AS length
WITH range(1, length) AS nums, pairs
WITH [i IN range(0, size(nums) - 1) | [nums[i], pairs[i]]] AS records
UNWIND records AS record
WITH record WHERE record[1][1] IS NOT NULL
WITH record
MERGE (c1:Command {id: record[0]})
    ON CREATE
        SET c1.dir = record[1][0][0]
        SET c1.units = record[1][0][1]
MERGE (c2:Command {id: record[0] + 1})
    ON CREATE
        SET c2.dir = record[1][1][0]
        SET c2.units = record[1][1][1]
CREATE (c1)-[:NEXT]->(c2);

// add a "origin" node with values to zero
MATCH (first)
WHERE NOT EXISTS {()-->(first)}
MERGE (origin:Command {id: 0})
SET origin.aim = 0
SET origin.position = 0
SET origin.depth = 0
SET origin.processed = true
CREATE (origin)-[:NEXT]->(first);

// periodically process first unprocessed node in path
// (apoc.periodic.commit -> fixed-point loop: one transaction per step, 1/0 when nothing is left)
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (a)-->(b) WHERE a.processed IS NOT NULL AND b.processed IS NULL
  WITH a.aim AS aim, a.position AS pos, a.depth AS depth, b.dir AS dir, b.units AS units, b
  SET b.position = CASE dir
      WHEN "up" THEN pos
      WHEN "down" THEN pos
      WHEN "forward" THEN pos + units
  END
  SET b.aim = CASE dir
      WHEN "up" THEN aim - units
      WHEN "down" THEN aim + units
      WHEN "forward" THEN aim
  END
  SET b.depth = CASE dir
      WHEN "up" THEN depth
      WHEN "down" THEN depth
      WHEN "forward" THEN (aim * units) + depth
  END
  SET b.processed = true
  RETURN CASE count(*) WHEN 0 THEN 1/0 ELSE count(*) END AS processed
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN sum(processed) AS _;

// get final answer
MATCH (n) WHERE NOT EXISTS {(n)-->()}
RETURN n.position * n.depth AS part2;
