// Advent of Code 2021 - Day 12: Passage Pathing  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/12
// Example = the second (middle) example of the puzzle, as in the original day12_test.cypher.
// The hop bounds (6 and 7 small caves) are the original's, tuned for its input.

MATCH (n) DETACH DELETE n;

CREATE CONSTRAINT cave_name_key IF NOT EXISTS
FOR (n:Cave)
REQUIRE n.name IS NODE KEY;

// (LOAD CSV -> split($data))
UNWIND split($data, '\n') AS line
WITH split(line, '-') AS vertices
MERGE (from:Cave {name: vertices[0]})
MERGE (to:Cave {name: vertices[1]})
MERGE (from)-[:CONNECTED_TO]->(to);

// (apoc.create.addLabels -> dynamic label SET c:$(...))
CYPHER 25
MATCH (c:Cave)
WITH c, CASE c.name = toLower(c.name)
WHEN true THEN ["Small"] ELSE ["Big"] END AS cave_type
SET c:$(cave_type)
RETURN count(c) AS _;

// prune (apoc.periodic.commit -> fixed-point loop; apoc.node.degree -> COUNT { })
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
    MATCH (:Small)--(small_small_leaf:Small)
    WHERE COUNT { (small_small_leaf)-[:CONNECTED_TO]-() } = 1
    AND NOT small_small_leaf.name IN ["start", "end"]
    DETACH DELETE small_small_leaf
    WITH count(small_small_leaf) AS limit
    RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS deleted
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS _;

// via Big cave
MATCH (s1:Small)-[:CONNECTED_TO]-(big:Big)-[:CONNECTED_TO]-(s2:Small)
WHERE id(s1) < id(s2)
MERGE (s1)-[:CONNECTED_TO {via: big.name}]->(s2);

//remove Big
MATCH (b:Big) DETACH DELETE b;

//compute part 1 (apoc.coll.occurrences -> list comprehension)
MATCH p = (s:Cave {name:"start"})-[:CONNECTED_TO*0..6]-(e:Cave {name:"end"})
WHERE all(c IN nodes(p) WHERE size([x IN nodes(p) WHERE x = c]) = 1)
RETURN count(p) AS part1;

// part 2

MATCH (n) DETACH DELETE n;

CREATE CONSTRAINT cave_name_key IF NOT EXISTS
FOR (n:Cave)
REQUIRE n.name IS NODE KEY;

UNWIND split($data, '\n') AS line
WITH split(line, '-') AS vertices
MERGE (from:Cave {name: vertices[0]})
MERGE (to:Cave {name: vertices[1]})
MERGE (from)-[:CONNECTED_TO]->(to);

CYPHER 25
MATCH (c:Cave)
WITH c, CASE c.name = toLower(c.name)
WHEN true THEN ["Small"] ELSE ["Big"] END AS cave_type
SET c:$(cave_type)
RETURN count(c) AS _;

// The original continues by folding Big caves and leaves into LOOP / via relationships and runs
//   MATCH p = (s:Cave {name:"start"})-[:CONNECTED_TO|LOOP*0..7]-(e:Cave {name:"end"})
//   ... WHERE <each small cave at most twice, one duplicate> WITH DISTINCT names, vias RETURN count(*)
// On the real input that pattern matches ~20M trails before the filter; Relate materializes var-length
// matches (memory grows with the number of matches, even under count(*)), so it passes 1.5 GB.
// Rewritten: level-by-level expansion of aggregated states (cave, visited small caves, twice?) as
// :State nodes in the fixed-point loop, on the unfolded cave graph.
CREATE (:State {level: 0, cave: "start", visited: ["start"], twice: false, n: 1});

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
    MATCH (st:State {level: loopx - 1}) WHERE st.cave <> "end"
    MATCH (:Cave {name: st.cave})-[:CONNECTED_TO]-(nb:Cave)
    WHERE nb.name <> "start"
    WITH st, nb, nb:Small AND nb.name IN st.visited AS revisit
    WHERE NOT (revisit AND st.twice)
    WITH nb.name AS cave,
         CASE WHEN nb:Small AND NOT revisit THEN coll.sort(st.visited + nb.name) ELSE st.visited END AS visited,
         st.twice OR revisit AS twice, sum(st.n) AS n
    CREATE (:State {level: loopx, cave: cave, visited: visited, twice: twice, n: n})
    WITH count(*) AS created
    RETURN CASE WHEN created = 0 THEN 1/0 ELSE created END AS created
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS levels;

MATCH (st:State {cave: "end"})
RETURN sum(st.n) AS part2, sum(CASE WHEN st.twice THEN 0 ELSE st.n END) AS part1_check;
