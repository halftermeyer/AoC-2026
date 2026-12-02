// Advent of Code 2022 - Day 12: Hill Climbing Algorithm  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/12
// Port: LOAD CSV + linenumber() -> UNWIND range over split($data, '\n'); apoc.nodes.link -> UNWIND range + CREATE;
// apoc.text.indexOf -> coll.indexOf(split(...)); GDS projection + gds.shortestPath.dijkstra (unit weights)
// -> MATCH SHORTEST 1 (source)-[:POSSIBLE_STEP]->{1,500}(target).
// The original's SOUTH linking ordered each column by lon (constant in the group); ordered by lat here.

MATCH (n) DETACH DELETE n;

CREATE INDEX square_lat_lon
IF NOT EXISTS
FOR (sq:Square) ON (sq.lat, sq.lon);

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines)-1) AS lat
WITH split(lines[lat], "") AS heights, lat
WITH lat, [lon IN range(0, size(heights)- 1) | {height:heights[lon], lon:lon, lat:lat}] AS squares
UNWIND squares AS square
CREATE (sq:Square) SET sq = square;

MATCH (anySq:Square)
WITH DISTINCT anySq.lat AS max_lat
ORDER BY max_lat DESC LIMIT 1
UNWIND range(0,max_lat) AS lat
MATCH (sq:Square WHERE sq.lat = lat)
WITH lat, sq, sq.lon AS lon
ORDER BY lon
WITH lat, collect(sq) AS squares
UNWIND range(0, size(squares)-2) AS i
WITH squares[i] AS a, squares[i+1] AS b
CREATE (a)-[:EAST]->(b);

MATCH (anySq:Square)
WITH DISTINCT anySq.lon AS max_lon
ORDER BY max_lon DESC LIMIT 1
UNWIND range(0,max_lon) AS lon
MATCH (sq:Square WHERE sq.lon = lon)
WITH lon, sq, sq.lat AS lat
ORDER BY lat
WITH lon, collect(sq) AS squares
UNWIND range(0, size(squares)-2) AS i
WITH squares[i] AS a, squares[i+1] AS b
CREATE (a)-[:SOUTH]->(b);

MATCH (sq:Square {height: 'S'})
SET sq:Initial
SET sq.height = 'a';

MATCH (sq:Square {height: 'E'})
SET sq:Destination
SET sq.height = 'z';

CYPHER 25
MATCH (sq:Square)
SET sq.elevation = coll.indexOf(
  split("abcdefghijklmnopqrstuvwxyz", ""), sq.height);

MATCH (sq_from:Square)-[r:EAST|SOUTH]-(sq_to)
WHERE sq_to.elevation <= sq_from.elevation + 1
MERGE (sq_from)-[:POSSIBLE_STEP
  {v_gain: sq_to.elevation - sq_from.elevation}]->(sq_to);

CYPHER 25
MATCH (source:Square&Initial), (target:Square&Destination)
MATCH p = SHORTEST 1 (source)-[:POSSIBLE_STEP]->{1,500}(target)
RETURN length(p) AS part1;

// ---------- Part 2 ----------
CYPHER 25
MATCH (source:Square WHERE source.height = 'a'), (target:Square&Destination)
MATCH p = SHORTEST 1 (source)-[:POSSIBLE_STEP]->{1,500}(target)
RETURN min(length(p)) AS part2;
