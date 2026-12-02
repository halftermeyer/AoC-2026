// Advent of Code 2017 - Day 7: Recursive Circus
// https://adventofcode.com/2017/day/7
// CS: Tree root | Graph: (:Prog)-[:HOLDS]->(:Prog)

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE size(trim(l)) > 0] AS l
LET parts = split(trim(l), ' -> ')
LET head_ = split(parts[0], ' ')
CREATE (:Prog {name: head_[0], weight: toInteger(replace(replace(head_[1], '(', ''), ')', '')),
               above: CASE WHEN size(parts) > 1 THEN split(parts[1], ', ') ELSE [] END});

CYPHER 25
MATCH (p:Prog) UNWIND p.above AS a
MATCH (q:Prog {name: a})
CREATE (p)-[:HOLDS]->(q);

// total weight of each sub-tower (the tower is a few levels deep)
CYPHER 25
MATCH (p:Prog)
SET p.total = COLLECT { MATCH (p)-[:HOLDS*0..20]->(d) RETURN sum(d.weight) }[0];

// the wrong program: the odd child of the deepest program whose children's totals differ
CYPHER 25
MATCH (root:Prog) WHERE NOT EXISTS { (:Prog)-[:HOLDS]->(root) }
MATCH (p:Prog)-[:HOLDS]->(c:Prog)
WITH root, p, collect(c) AS kids
WHERE size(coll.distinct([k IN kids | k.total])) > 1
WITH root, p, kids ORDER BY p.total ASC LIMIT 1
LET totals = [k IN kids | k.total]
LET good = head([t IN totals WHERE size([u IN totals WHERE u = t]) > 1])
LET odd = head([k IN kids WHERE k.total <> good])
RETURN root.name AS part1, odd.weight + good - odd.total AS part2;
