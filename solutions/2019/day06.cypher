// Advent of Code 2019 - Day 6: Universal Orbit Map
// https://adventofcode.com/2019/day/6
// A (:Body)-[:ORBITS]->(:Body) tree. A fixed-point loop walks it from COM one level per round and gives each body
// the list of its ancestors (anc, from COM down). Part 1 = sum of the list sizes. Part 2: YOU and SAN share the
// prefix of their ancestor lists up to their closest common ancestor; the transfers are what remains of both lists.
// Rounds are as many as the tree is deep (no var-length walk, so no hop bound).

CREATE INDEX body_name IF NOT EXISTS FOR (b:Body) ON (b.name);

CYPHER 25
LET pairs = [l IN split(trim($data), '\n') | split(trim(l), ')')]
UNWIND coll.distinct([p IN pairs | p[0]] + [p IN pairs | p[1]]) AS name
CREATE (:Body {name: name});

CYPHER 25
UNWIND [l IN split(trim($data), '\n') | split(trim(l), ')')] AS p
MATCH (a:Body {name: p[0]}), (b:Body {name: p[1]})
CREATE (b)-[:ORBITS]->(a);

MATCH (c:Body {name: 'COM'}) SET c.anc = [];

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  OPTIONAL MATCH (b:Body WHERE b.anc IS NULL)-[:ORBITS]->(a:Body WHERE a.anc IS NOT NULL)
  SET b.anc = a.anc + [a.name]
  WITH count(b) AS n
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS depth;

MATCH (b:Body)
WITH sum(size(b.anc)) AS part1
OPTIONAL MATCH (y:Body {name: 'YOU'}), (s:Body {name: 'SAN'})
LET common = size([i IN range(0, size(coalesce(y.anc, [])) - 1) WHERE y.anc[i] = s.anc[i]])
RETURN part1, size(y.anc) + size(s.anc) - 2 * common AS part2;
