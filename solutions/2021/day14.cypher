// Advent of Code 2021 - Day 14: Extended Polymerization  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/14
// day14_part1.cypher (the polymer as a linked list) + day14_part2.cypher (pair counts).
// The original part 1 ends after ORDER BY with no RETURN: completed with max - min.

CREATE CONSTRAINT element IF NOT EXISTS
FOR (el:Element)
REQUIRE (el.element, el.id) IS NODE KEY;

CREATE INDEX rule_elements IF NOT EXISTS FOR (rule:Rule) ON (rule.left, rule.right);

CREATE INDEX next_step IF NOT EXISTS FOR ()-[r:NEXT]-() ON (r.step);

// (apoc.periodic.commit batched delete -> CALL IN TRANSACTIONS)
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

// (LOAD CSV -> split($data); apoc.create.uuid -> randomUUID(); apoc.coll.pairsMin -> list comprehension)
CYPHER 25
UNWIND split($data, '\n') AS polymerTemplate
WITH polymerTemplate
WHERE NOT polymerTemplate CONTAINS "->" AND size(polymerTemplate) > 0
WITH  [el IN split(polymerTemplate, '') | {element: el, id: randomUUID()}] AS polymerTemplate
UNWIND [i IN range(0, size(polymerTemplate) - 2) | [polymerTemplate[i], polymerTemplate[i + 1]]] AS pair
MERGE (e1:Element {element:pair[0].element, id:pair[0].id})
MERGE (e2:Element {element:pair[1].element, id:pair[1].id})
CREATE (e1)-[:NEXT {step: 0}]->(e2);

UNWIND split($data, '\n') AS rule
WITH rule WHERE rule CONTAINS "->"
WITH split(rule, " -> ") AS rule
WITH split(rule[0], '')[0] AS el_left, split(rule[0], '')[1] AS el_right, trim(rule[1]) as el_between
MERGE (:Rule {left: el_left, right: el_right, between: el_between});

// part 1

// apply rules (apoc.periodic.iterate batchSize 1 -> CALL IN TRANSACTIONS OF 1 ROW)
UNWIND range(1,10) AS step
CALL (step) {
  MATCH (left:Element)-[r:NEXT]->(right:Element), (rule:Rule)
  WHERE r.step = step - 1
  AND rule.left = left.element
  AND rule.right = right.element
  CREATE (between:Element {element:rule.between, id:randomUUID()})
  CREATE (left)-[:NEXT {step: step}]->(between)-[:NEXT {step: step}]->(right)
} IN TRANSACTIONS OF 1 ROW;

// get result
MATCH (el:Element)-[r:NEXT]-(t)
WHERE r.step = 10
WITH DISTINCT el
WITH el.element AS elemeny, count(el) AS number_el
ORDER BY number_el DESC
WITH collect(number_el) AS counts
RETURN counts[0] - counts[-1] AS part1;

// part 2
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

CREATE CONSTRAINT pair IF NOT EXISTS
FOR (p:Pair)
REQUIRE (p.step, p.left, p.right) IS NODE KEY;
CREATE CONSTRAINT step IF NOT EXISTS
FOR (s:Step)
REQUIRE (s.step) IS NODE KEY;

CREATE INDEX rule_elements IF NOT EXISTS FOR (rule:Rule) ON (rule.left, rule.right);

// rules
UNWIND split($data, '\n') AS rule
WITH rule WHERE rule CONTAINS "->"
WITH split(rule, " -> ") AS rule
WITH split(rule[0], '')[0] AS el_left, split(rule[0], '')[1] AS el_right, trim(rule[1]) as el_between
MERGE (:Rule {left: el_left, right: el_right, between: el_between});

// extremities (apoc.create.setProperties -> dynamic property SET n[key])
UNWIND split($data, '\n') AS polymerTemplate
WITH polymerTemplate
WHERE NOT polymerTemplate CONTAINS "->" AND size(polymerTemplate) > 0
WITH polymerTemplate AS polymerTemplate
WITH left(polymerTemplate,1) AS left, ""+ right(polymerTemplate,1) AS right
CREATE (extremities:Extremities {first: left, last: right,  cardinality:1})
WITH extremities, left, right
SET extremities[left] = 1, extremities[right] = 1
RETURN extremities AS node;

// first line
CYPHER 25
UNWIND split($data, '\n') AS polymerTemplate
WITH polymerTemplate
WHERE NOT polymerTemplate CONTAINS "->" AND size(polymerTemplate) > 0
WITH split(polymerTemplate, '') AS polymerTemplate
UNWIND [i IN range(0, size(polymerTemplate) - 2) | [polymerTemplate[i], polymerTemplate[i + 1]]] AS pair
WITH pair, count(pair) AS cardinality
CREATE (p:Pair {left:pair[0], right: pair[1], label:pair[0]+pair[1],  cardinality: cardinality, step: 0})
RETURN p;

// apply the grammar 40 times (apoc.periodic.commit -> fixed-point loop)
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (p:Pair)
  WITH max(p.step) AS last_step
  MATCH (p:Pair)
  WHERE p.step = last_step AND last_step < 40
  WITH p, last_step
  MATCH (r:Rule)
  WHERE r.left = p.left
  AND r.right = p.right
  WITH [[p.left, r.between],[r.between, p.right]] AS spawn_pairs, p, last_step
  UNWIND spawn_pairs AS spawn_pair
  WITH spawn_pair, sum(p.cardinality) AS cardinality, last_step
  CREATE (spawn_p:Pair {left:spawn_pair[0], right: spawn_pair[1], label:spawn_pair[0]+spawn_pair[1],  cardinality: cardinality, step: last_step + 1})
  WITH count(spawn_p) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

//get the result
CALL {
    MATCH (p:Pair)
    RETURN  p.left AS el
UNION
    MATCH (p:Pair)
    RETURN  p.right AS el
}
WITH el
CALL {
    WITH el
    MATCH (n:Pair)
    WHERE n.step = 40 AND n.left CONTAINS el
    RETURN sum(n.cardinality) AS cardinality
UNION ALL
    WITH el
    MATCH (n:Pair)
    WHERE n.step = 40 AND n.right CONTAINS el
    RETURN sum(n.cardinality) AS cardinality
}
WITH el, sum(cardinality) AS cardinality
MATCH (ex:Extremities)
WITH el, cardinality + CASE el IN [ex.first, ex.last] WHEN true THEN 1 ELSE 0 END AS cardinality
WITH el, cardinality ORDER BY cardinality DESC
WITH collect(cardinality) AS cardinalities
WITH cardinalities
RETURN (cardinalities[0]-cardinalities[-1])/2 AS part2;
