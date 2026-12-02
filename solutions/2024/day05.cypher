// Advent of Code 2024 - Day 5: Print Queue
// https://adventofcode.com/2024/day/5
// $data = puzzle input. Statements end with ';' at end of line.
// Graph: (:Page {n})-[:BEFORE]->(:Page) for every rule. An update is in order when every rule edge between two
// of its pages goes forward in the list. The rules are total on each update, so in the corrected order a page's
// position is the number of its pages with an edge into it: part 2's middle page has size(u) / 2 of them.

CREATE INDEX page_n IF NOT EXISTS FOR (p:Page) ON (p.n);

CYPHER 25
UNWIND split($data, '\n') AS line
WITH line WHERE line CONTAINS '|'
UNWIND split(line, '|') AS n
WITH DISTINCT toInteger(n) AS n
CREATE (:Page {n: n})
RETURN count(*) AS pages;

CYPHER 25
UNWIND split($data, '\n') AS line
WITH line WHERE line CONTAINS '|'
MATCH (a:Page {n: toInteger(split(line, '|')[0])}), (b:Page {n: toInteger(split(line, '|')[1])})
CREATE (a)-[:BEFORE]->(b)
RETURN count(*) AS rules;

CYPHER 25
UNWIND split($data, '\n') AS line
WITH [x IN split(line, ',') | toInteger(x)] AS u WHERE line CONTAINS ','
CALL (u) {
  MATCH (a:Page)-[:BEFORE]->(b:Page) WHERE a.n IN u AND b.n IN u
  RETURN collect([a.n, b.n]) AS edges
}
LET ok = all(e IN edges WHERE coll.indexOf(u, e[0]) < coll.indexOf(u, e[1]))
RETURN sum(CASE WHEN ok THEN u[size(u) / 2] ELSE 0 END) AS part1,
       sum(CASE WHEN ok THEN 0
                ELSE head([x IN u WHERE size([e IN edges WHERE e[1] = x]) = size(u) / 2]) END) AS part2;
