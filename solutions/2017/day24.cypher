// Advent of Code 2017 - Day 24: Electromagnetic Moat
// https://adventofcode.com/2017/day/24
// CS: Longest-trail search | Graph: ports are nodes, components are relationships (2/2 is a self-loop)
// A bridge is a trail from port 0 (Cypher's relationship uniqueness = each component used once); the walk is
// undirected since a component can be used either way round.

CREATE INDEX port_n FOR (p:Port) ON (p.n);

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE trim(l) <> '' | [x IN split(trim(l), '/') | toInteger(x)]] AS c
MERGE (a:Port {n: c[0]})
MERGE (b:Port {n: c[1]})
CREATE (a)-[:COMPONENT {s: c[0] + c[1]}]->(b);

// Bridges are enumerated per 5-component prefix (one CALL each), so only one prefix's trails are held in memory
// at a time; the shorter bridges are counted by the first MATCH.
CYPHER 25
MATCH (:Port {n: 0})-[cs:COMPONENT]-{1,5}()
WITH collect([reduce(t = 0, c IN cs | t + c.s), size(cs)]) AS short
OPTIONAL MATCH (:Port {n: 0})-[p:COMPONENT]-{5}(x)
// re-bound as a plain list: Relate rejects a group variable in the quantified predicate below
WITH short, x, [r IN p | r] AS pre
CALL (pre, x) {
  MATCH (x)-[cs:COMPONENT WHERE NOT cs IN pre]-{1,60}()
  WITH reduce(t = 0, c IN pre + cs | t + c.s) AS strength, size(pre) + size(cs) AS len
  RETURN max(strength) AS best, max(len * 100000 + strength) AS best2
}
WITH short, max(best) AS best, max(best2) AS best2
// part 2: longest bridge first, then strongest: maximise length * 100000 + strength
RETURN coll.max([b IN short | b[0]] + [coalesce(best, 0)]) AS part1,
       coll.max([b IN short | b[1] * 100000 + b[0]] + [coalesce(best2, 0)]) % 100000 AS part2;
