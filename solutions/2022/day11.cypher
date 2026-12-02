// Advent of Code 2022 - Day 11: Monkey in the Middle  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/11
// Port: LOAD CSV FIELDTERMINATOR "\n" (whole file as one row, blank line = null) -> split($data, '\n');
// apoc.coll.split(line, null) -> reduce; apoc.periodic.commit -> fixed-point loop;
// apoc.cypher.run(apoc.text.replace("RETURN <item> <op> <operand>", "old", item)) (dynamic Cypher, one call per
// item) -> CASE on the operator with the operand resolved in the same way ("old" -> item).
// Part 1 and part 2 each start from an empty graph, as in the original.
// @params {round1: 20, round2: 10000}
// @example-params {round1: 20, round2: 10000}

// ===================== PART 1 =====================
MATCH (n) DETACH DELETE n;

CYPHER 25
WITH [x IN split($data, '\n') | CASE x WHEN '' THEN null ELSE x END] AS line
UNWIND reduce(acc = [[]], x IN line |
  CASE WHEN x IS null THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH {
    monkey: toInteger(split(split(value[0], " ")[1], ":")[0]),
    items: [item IN split(substring(value[1],18), ", ") | toInteger(item)],
    operator: split(value[2], " ")[-2],
    operand: split(value[2], " ")[-1],
    test_div: toInteger(split(value[3], " ")[-1]),
    monkey_true: toInteger(split(value[4], " ")[-1]),
    monkey_false: toInteger(split(value[5], " ")[-1]),
    inspected_total: 0,
    round: 0
} AS monkey
CREATE (m:Monkey) SET m = monkey;

MATCH (m:Monkey)
MATCH (m_true:Monkey WHERE m_true.monkey = m.monkey_true)
CREATE (m)-[:THROWS_TO {when: true}]->(m_true);

MATCH (m:Monkey)
MATCH (m_false:Monkey WHERE m_false.monkey = m.monkey_false)
CREATE (m)-[:THROWS_TO {when: false}]->(m_false);

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // periodic.commit commits the turn that brings limit to 0; the 1/0 loop would roll it back,
  // so the stop test runs before the turn
  WITH COUNT {(m:Monkey WHERE m.round < $round1)} AS todo
  WITH CASE WHEN todo = 0 THEN 1/0 ELSE todo END AS todo
  MATCH (m:Monkey WHERE m.round < $round1)
  WITH m.round AS round, m.monkey AS monkey, m
  ORDER BY round, monkey LIMIT 1
  SET m.inspected_total = m.inspected_total + size(m.items)
  SET m.round = m.round + 1
  WITH m, m.items AS items
  SET m.items = []
  WITH m, items
  UNWIND items AS item
  WITH m, item, CASE m.operand WHEN "old" THEN item ELSE toInteger(m.operand) END AS operand
  WITH m, CASE m.operator WHEN "*" THEN item * operand WHEN "+" THEN item + operand END AS new
  WITH new / 3 AS new_val, m
  WITH new_val % m.test_div = 0 AS test, new_val, m
  OPTIONAL MATCH (m)-[:THROWS_TO {when: test}]->(other:Monkey)
  WITH m, other, collect(new_val) AS new_items
  SET other.items = other.items + new_items
  WITH collect(m) AS _
  WITH COUNT {(m:Monkey WHERE m.round < $round1)} AS limit
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS turns;

MATCH (m:Monkey)
WITH m, m.inspected_total AS inspected
ORDER BY inspected DESC
LIMIT 2
WITH collect(inspected) AS inspected
RETURN reduce(acc = 1, x IN inspected | acc * x) AS part1;

// ===================== PART 2 =====================
MATCH (n) DETACH DELETE n;

CYPHER 25
WITH [x IN split($data, '\n') | CASE x WHEN '' THEN null ELSE x END] AS line
UNWIND reduce(acc = [[]], x IN line |
  CASE WHEN x IS null THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH {
    monkey: toInteger(split(split(value[0], " ")[1], ":")[0]),
    items: [item IN split(substring(value[1],18), ", ") | toInteger(item)],
    operator: split(value[2], " ")[-2],
    operand: split(value[2], " ")[-1],
    test_div: toInteger(split(value[3], " ")[-1]),
    monkey_true: toInteger(split(value[4], " ")[-1]),
    monkey_false: toInteger(split(value[5], " ")[-1]),
    inspected_total: 0,
    round: 0
} AS monkey
CREATE (m:Monkey) SET m = monkey;

MATCH (m:Monkey)
MATCH (m_true:Monkey WHERE m_true.monkey = m.monkey_true)
CREATE (m)-[:THROWS_TO {when: true}]->(m_true);

MATCH (m:Monkey)
MATCH (m_false:Monkey WHERE m_false.monkey = m.monkey_false)
CREATE (m)-[:THROWS_TO {when: false}]->(m_false);

// prod is lcm because set of test_div relatively prime
MATCH (m:Monkey)
WITH collect(m.test_div) AS test_vals
WITH reduce(acc=1, v IN test_vals | acc * v) AS prod_test_div
MATCH (m:Monkey)
SET m.prod_test_div = prod_test_div;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // periodic.commit commits the turn that brings limit to 0; the 1/0 loop would roll it back,
  // so the stop test runs before the turn
  WITH COUNT {(m:Monkey WHERE m.round < $round2)} AS todo
  WITH CASE WHEN todo = 0 THEN 1/0 ELSE todo END AS todo
  MATCH (m:Monkey WHERE m.round < $round2)
  WITH m.round AS round, m.monkey AS monkey, m
  ORDER BY round, monkey LIMIT 1
  SET m.inspected_total = m.inspected_total + size(m.items)
  SET m.round = m.round + 1
  WITH m, m.items AS items
  SET m.items = []
  WITH m, items
  UNWIND items AS item
  WITH m, item, CASE m.operand WHEN "old" THEN item ELSE toInteger(m.operand) END AS operand
  WITH m, CASE m.operator WHEN "*" THEN item * operand WHEN "+" THEN item + operand END AS new
  WITH new % m.prod_test_div AS new_val, m
  WITH new_val % m.test_div = 0 AS test, new_val, m
  OPTIONAL MATCH (m)-[:THROWS_TO {when: test}]->(other:Monkey)
  WITH m, other, collect(new_val) AS new_items
  SET other.items = other.items + new_items
  WITH collect(m) AS _
  WITH COUNT {(m:Monkey WHERE m.round < $round2)} AS limit
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS turns;

MATCH (m:Monkey)
WITH m, m.inspected_total AS inspected
ORDER BY inspected DESC
LIMIT 2
WITH collect(inspected) AS inspected
RETURN reduce(acc = 1, x IN inspected | acc * x) AS part2;
