// Advent of Code 2026 - Day 1: Dusty Shed (graph variant)
// https://adventofcode.com/2026/day/1
// $data = puzzle input. Statements end with ';' at end of line.
// Every line of the list is a (:Find {line}) pointing [:OF] to its (:Part {id}), and the finds are chained in list
// order by [:NEXT]. How common a part is becomes its number of incoming [:OF] relationships, its in-degree.

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
WITH DISTINCT toInteger(line) AS id
CREATE (:Part {id: id});

CYPHER 25
CREATE INDEX part_id IF NOT EXISTS FOR (p:Part) ON (p.id);

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l <> '']
UNWIND range(0, size(lines) - 1) AS i
MATCH (p:Part {id: toInteger(lines[i])})
CREATE (:Find {line: i + 1})-[:OF]->(p);

CYPHER 25
CREATE INDEX find_line IF NOT EXISTS FOR (f:Find) ON (f.line);

CYPHER 25
MATCH (a:Find), (b:Find {line: a.line + 1})
CREATE (a)-[:NEXT]->(b);

// part 1: the three parts with the most finds pointing at them, multiplied
CYPHER 25
MATCH (p:Part)
WITH p, COUNT { (p)<-[:OF]-(:Find) } AS finds
ORDER BY finds DESC
LIMIT 3
RETURN reduce(x = 1, q IN collect(p) | x * q.id) AS part1;

// part 2: the three with the fewest
CYPHER 25
MATCH (p:Part)
WITH p, COUNT { (p)<-[:OF]-(:Find) } AS finds
ORDER BY finds ASC
LIMIT 3
RETURN reduce(x = 1, q IN collect(p) | x * q.id) AS part2;
