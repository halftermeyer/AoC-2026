// Advent of Code 2022 - Day 6: Tuning Trouble  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/6
// Port: LOAD CSV ... LIMIT 1 -> split($data, '\n')[0]; apoc.nodes.link -> UNWIND range + CREATE;
// apoc.coll.toSet -> coll.distinct. Example: first sample of the page (7 / 19).
// Part 1 and part 2 share the same graph (the original rebuilt it in each file).

MATCH (n) DETACH DELETE n;

CYPHER 25
WITH split($data, '\n')[0] AS line
WITH split(line, "") AS cs
WITH [ix IN range(0, size(cs)-1)|{ix: ix, sym: cs[ix]}] AS cs
UNWIND cs AS c
CREATE (ch:Char) SET ch = c;

MATCH (c:Char)
WITH c ORDER BY c.ix
WITH collect (c) AS cs
UNWIND range(0, size(cs)-2) AS i
WITH cs[i] AS a, cs[i+1] AS b
CREATE (a)-[:NEXT]->(b);

CYPHER 25
MATCH p=(c1)-[*3]->(c4)
WITH
  size(coll.distinct([c IN nodes(p) | c.sym])) = 4 AS valid,
  c4.ix + 1 AS nth
WHERE valid
WITH valid, nth
ORDER BY nth
RETURN nth AS part1
LIMIT 1;

CYPHER 25
MATCH p=(c1)-[*13]->(c14)
WITH
  size(coll.distinct([c IN nodes(p) | c.sym])) = 14 AS valid,
  c14.ix + 1 AS nth
WHERE valid
WITH valid, nth
ORDER BY nth
RETURN nth AS part2
LIMIT 1;
