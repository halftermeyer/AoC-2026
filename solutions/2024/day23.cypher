// Advent of Code 2024 - Day 23: LAN Party
// https://adventofcode.com/2024/day/23
// $data = puzzle input. Statements end with ';' at end of line.
// Graph: (:Computer {name})-[:LINK]->(:Computer). Part 1 is a triangle pattern, each triangle counted once by
// ordering the names. Part 2 (maximum clique): computers numbered in name order with neighbour lists; for each
// computer a, grow every clique whose smallest member is a, level by level: a clique C with candidates K (later
// computers linked to all of C) extends by each v in K, keeping the candidates after v that are linked to v.
// The last non-empty level holds a largest clique with smallest member a; the answer is the largest overall.

CREATE INDEX computer_name IF NOT EXISTS FOR (c:Computer) ON (c.name);

CYPHER 25
LET pairs = [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), '-')]
UNWIND coll.distinct(coll.flatten(pairs)) AS name
CREATE (:Computer {name: name});

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE trim(l) <> '' | split(trim(l), '-')] AS p
MATCH (a:Computer {name: p[0]}), (b:Computer {name: p[1]})
CREATE (a)-[:LINK]->(b);

// part 1
MATCH (a:Computer)-[:LINK]-(b:Computer)-[:LINK]-(c:Computer)-[:LINK]-(a)
WHERE a.name < b.name AND b.name < c.name
  AND (a.name STARTS WITH 't' OR b.name STARTS WITH 't' OR c.name STARTS WITH 't')
RETURN count(*) AS part1;

// part 2
CYPHER 25
MATCH (c:Computer)
WITH c ORDER BY c.name
WITH collect(c) AS cs
LET idx = [c IN cs | elementId(c)]
UNWIND range(0, size(cs) - 1) AS i
MATCH (c:Computer)-[:LINK]-(n:Computer) WHERE elementId(c) = idx[i]
WITH i, coll.sort(collect(coll.indexOf(idx, elementId(n)))) AS nb, [c IN cs | c.name] AS names
ORDER BY i
WITH collect(nb) AS adj, names
UNWIND range(0, size(adj) - 1) AS a
// st = [largest clique so far, frontier of [clique, candidates]]
LET best = reduce(st = [[a], [[[a], [v IN adj[a] WHERE v > a]]]], lvl IN range(1, 30) |
  CASE WHEN size(st[1]) = 0 THEN st ELSE
    head([nx IN [coll.flatten([ck IN st[1] | [v IN ck[1] | [ck[0] + [v], [w IN ck[1] WHERE w > v AND w IN adj[v]]]]])] |
      [CASE WHEN size(nx) > 0 THEN nx[0][0] ELSE st[0] END, nx]]) END)[0]
WITH names, best ORDER BY size(best) DESC LIMIT 1
RETURN string.join([v IN best | names[v]], ',') AS part2;
