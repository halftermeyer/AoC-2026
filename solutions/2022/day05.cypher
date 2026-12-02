// Advent of Code 2022 - Day 5: Supply Stacks  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/5
// Port: LOAD CSV (whole file as one row, blank line = null -> "---") -> split($data, '\n') with '' -> "---";
// apoc.coll.split(input, "---") -> reduce; apoc.nodes.link -> UNWIND range + CREATE;
// apoc.periodic.commit -> fixed-point loop (CALL {...} IN TRANSACTIONS OF 1 ROW, 1/0 to stop);
// apoc.text.join -> string.join. Part 1 and part 2 each start from an empty graph, as in the original.

// ===================== PART 1 =====================
MATCH (n) DETACH DELETE n;

// *** PARSING STACKS ***

// CREATE STACKS BOTTOM
CYPHER 25
WITH [x IN split($data, '\n') | coalesce(CASE x WHEN '' THEN null ELSE x END, "---")] AS input
UNWIND reduce(acc = [[]], x IN input |
  CASE x WHEN "---" THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH collect(value) AS input
WITH input[0] AS stacks
WITH REVERSE(stacks) AS stacks
WITH [x IN range(1,(size(stacks[0])+1)/4) | 1 + 4*(x-1)] AS indices, stacks
FOREACH (ix IN indices | MERGE (:Stack:Top {id: split(stacks[0],"")[ix], ix: ix}));

// STACK STUFFS
CYPHER 25
MATCH (stack:Stack)
WITH [x IN split($data, '\n') | coalesce(CASE x WHEN '' THEN null ELSE x END, "---")] AS input, stack
UNWIND reduce(acc = [[]], x IN input |
  CASE x WHEN "---" THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH collect(value) AS input, stack
WITH input[0] AS stacks, stack
WITH [x IN REVERSE(stacks)[1..] | split(x,"")[stack.ix]] AS crates, stack
WITH [x IN crates WHERE x <> " "] AS crates, stack
UNWIND crates AS crate
CALL {
  WITH stack, crate
  MATCH (t:Top WHERE t.id = stack.id)
  CREATE (c:Crate:Top {mark: crate, id: stack.id})
  CREATE (t)-[:IS_BELOW]->(c)
  REMOVE t:Top
};

// *** PARSING PROCEDURE ***
CYPHER 25
WITH [x IN split($data, '\n') | coalesce(CASE x WHEN '' THEN null ELSE x END, "---")] AS input
UNWIND reduce(acc = [[]], x IN input |
  CASE x WHEN "---" THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH collect(value) AS input
WITH input[1] AS steps
UNWIND steps AS step
WITH split(step, " ") AS step
WITH step[1] AS number, step[3] AS from_stack, step[5] AS to_stack
CREATE (step:Step{from_stack: from_stack, to_stack: to_stack, number: toInteger(number)})
WITH collect(step) AS steps
UNWIND range(0, size(steps)-2) AS i
WITH steps[i] AS a, steps[i+1] AS b
CREATE (a)-[:NEXT]->(b);

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (step:Step WHERE step.number <> 0)
  OPTIONAL MATCH (prev)-[:NEXT]->(step)
  WITH step, prev
  WHERE prev IS null OR prev.number = 0
  WITH step.number AS number, step.from_stack AS from_stack, step.to_stack AS to_stack, step
  MATCH (:Stack {id: from_stack})-[:IS_BELOW*0..]->(target:Top)
  MATCH (new_top)-[old:IS_BELOW]->(target)
  SET new_top:Top
  DELETE old
  WITH number, from_stack, to_stack, target, step
  MATCH (:Stack {id: to_stack})-[:IS_BELOW*0..]->(old_top:Top)
  REMOVE old_top:Top
  CREATE (old_top)-[:IS_BELOW]->(target)
  SET step.number = step.number - 1
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS moves;

MATCH (s:Stack)-[:IS_BELOW*0..]->(top:Top)
WITH s.id AS id, top.mark AS mark ORDER BY id
RETURN string.join(collect(mark), "") AS part1;

// ===================== PART 2 =====================
MATCH (n) DETACH DELETE n;

// *** PARSING STACKS ***

// CREATE STACKS BOTTOM
CYPHER 25
WITH [x IN split($data, '\n') | coalesce(CASE x WHEN '' THEN null ELSE x END, "---")] AS input
UNWIND reduce(acc = [[]], x IN input |
  CASE x WHEN "---" THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH collect(value) AS input
WITH input[0] AS stacks
WITH REVERSE(stacks) AS stacks
WITH [x IN range(1,(size(stacks[0])+1)/4) | 1 + 4*(x-1)] AS indices, stacks
FOREACH (ix IN indices | MERGE (:Stack:Top {id: split(stacks[0],"")[ix], ix: ix}));

// STACK STUFFS
CYPHER 25
MATCH (stack:Stack)
WITH [x IN split($data, '\n') | coalesce(CASE x WHEN '' THEN null ELSE x END, "---")] AS input, stack
UNWIND reduce(acc = [[]], x IN input |
  CASE x WHEN "---" THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH collect(value) AS input, stack
WITH input[0] AS stacks, stack
WITH [x IN REVERSE(stacks)[1..] | split(x,"")[stack.ix]] AS crates, stack
WITH [x IN crates WHERE x <> " "] AS crates, stack
UNWIND crates AS crate
CALL {
  WITH stack, crate
  MATCH (t:Top WHERE t.id = stack.id)
  CREATE (c:Crate:Top {mark: crate, id: stack.id})
  CREATE (t)-[:IS_BELOW]->(c)
  REMOVE t:Top
};

// *** PARSING PROCEDURE ***
CYPHER 25
WITH [x IN split($data, '\n') | coalesce(CASE x WHEN '' THEN null ELSE x END, "---")] AS input
UNWIND reduce(acc = [[]], x IN input |
  CASE x WHEN "---" THEN acc + [[]] ELSE acc[..-1] + [acc[-1] + x] END) AS value
WITH collect(value) AS input
WITH input[1] AS steps
UNWIND steps AS step
WITH split(step, " ") AS step
WITH step[1] AS number, step[3] AS from_stack, step[5] AS to_stack
CREATE (step:Step{from_stack: from_stack, to_stack: to_stack, number: toInteger(number)})
WITH collect(step) AS steps
UNWIND range(0, size(steps)-2) AS i
WITH steps[i] AS a, steps[i+1] AS b
CREATE (a)-[:NEXT]->(b);

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (step:Step)
  WHERE NOT EXISTS {()-->(step)}
  WITH step.number AS number, step.from_stack AS from_stack, step.to_stack AS to_stack, step
  MATCH (:Stack {id: from_stack})-[:IS_BELOW*0..]->(top:Top)
  MATCH p=(new_top)-[old:IS_BELOW]->(target)-[:IS_BELOW*0..]->(top)
  WHERE size(relationships(p)) = number
  SET new_top:Top
  DELETE old
  WITH number, from_stack, to_stack, target, step
  MATCH (:Stack {id: to_stack})-[:IS_BELOW*0..]->(old_top:Top)
  REMOVE old_top:Top
  CREATE (old_top)-[:IS_BELOW]->(target)
  DETACH DELETE step
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS moves;

MATCH (s:Stack)-[:IS_BELOW*0..]->(top:Top)
WITH s.id AS id, top.mark AS mark ORDER BY id
RETURN string.join(collect(mark), "") AS part2;
