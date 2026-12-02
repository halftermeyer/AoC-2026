// Advent of Code 2021 - Day 17: Trick Shot  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/17
// The original hard-codes its target area (x=217..240, y=-126..-69) in the loop and the final query:
// here the bounds are parsed from $data in each statement.

CREATE INDEX prob_coord IF NOT EXISTS
FOR (n:Probe)
ON (n.x,n.y);

MATCH (n) DETACH DELETE n;

// (LOAD CSV (comma-separated fields) -> split($data, ','))
WITH split($data, ',') AS line
WITH [x IN split(split(line[0],'=')[1],'..') | toInteger(x)] AS xs,
[x IN split(split(line[1],'=')[1],'..') | toInteger(x)] AS ys
FOREACH (vx IN range(0, xs[1]) |
    FOREACH (vy IN range(ys[0], -ys[0]+1) |
        CREATE (:Probe:Init {x: 0, y: 0, vx: vx, vy: vy})
    )
);

// (apoc.periodic.commit -> fixed-point loop; Neo4j 4 EXISTS((pattern)) -> EXISTS { })
CYPHER 25
LET line = split($data, ',')
LET xs = [x IN split(split(line[0],'=')[1],'..') | toInteger(x)]
LET ys = [x IN split(split(line[1],'=')[1],'..') | toInteger(x)]
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx, xs, ys) {
  MATCH (p:Probe)
  WHERE NOT EXISTS { (p)-[:NEXT_STEP]->() }
  AND p.x < xs[1] AND p.y > ys[0]
  CREATE (next:Probe {x: p.x+p.vx, y: p.y + p.vy,
                  vx: CASE p.vx = 0 WHEN true THEN 0
                          ELSE CASE p.vx > 0
                              WHEN true THEN p.vx - 1
                              ELSE p.vx + 1
                          END
                      END,
                  vy: p.vy - 1})
  MERGE (p)-[:NEXT_STEP]->(next)
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

// (apoc.coll.max -> coll.max)
CYPHER 25
LET line = split($data, ',')
LET xs = [x IN split(split(line[0],'=')[1],'..') | toInteger(x)]
LET ys = [x IN split(split(line[1],'=')[1],'..') | toInteger(x)]
MATCH path=(p:Probe:Init)-[:NEXT_STEP*]->(t:Probe)
WHERE xs[0]<=t.x<=xs[1]
AND ys[0] <= t.y <= ys[1]
WITH coll.max([x IN nodes(path) | x.y]) as max_height, p
RETURN max(max_height) AS part1, count(DISTINCT p) AS part2;
