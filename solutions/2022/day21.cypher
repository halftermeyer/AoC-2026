// Advent of Code 2022 - Day 21: Monkey Math  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/21
// Port: LOAD CSV -> split($data, '\n'); apoc.cypher.run("RETURN " + l + op + r) -> CASE on the operator;
// apoc.periodic.commit -> fixed-point loop; apoc.cypher.runMany(10 rules) inside periodic.commit -> one loop
// body running the rules as sequential CALL {} blocks. That second loop returns the work LEFT (monkeys still
// without a value), so its "nothing left" test is done first (the 1/0 loop rolls back its last round).

// ===================== PART 1 =====================
MATCH (n) DETACH DELETE n;

CREATE CONSTRAINT monkey_name
IF NOT EXISTS
FOR (m:Monkey) REQUIRE (m.name) IS NODE KEY;

UNWIND split($data, '\n') AS line
WITH split(line, ": ") AS line
WITH line[0] AS name, split(line[1], " ") AS says
WHERE size (says) = 1
WITH name, toInteger(says[0]) AS value
MERGE (m:Monkey {name:name})
    SET m.value = value;

UNWIND split($data, '\n') AS line
WITH split(line, ": ") AS line
WITH line[0] AS name, split(line[1], " ") AS says
WHERE size (says) = 3
WITH name, says[0] AS left_monkey, says[2] AS right_monkey, says [1] AS op
MERGE (m:Monkey {name:name})
    SET m.op = op
MERGE (l:Monkey {name:left_monkey})
MERGE (r:Monkey {name:right_monkey})
CREATE (m)-[:LEFT]->(l)
CREATE (m)-[:RIGHT]->(r);

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (l:Monkey)<-[:LEFT]-(m:Monkey)-[:RIGHT]->(r:Monkey)
  WHERE l.value IS NOT NULL
  AND m.value IS NULL
  AND r.value IS NOT NULL
  WITH m, CASE m.op
    WHEN '+' THEN l.value + r.value
    WHEN '-' THEN l.value - r.value
    WHEN '*' THEN l.value * r.value
    WHEN '/' THEN l.value / r.value
  END AS number
  SET m.value = number
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (m:Monkey {name:"root"}) RETURN m.value AS part1;

// ===================== PART 2 =====================
MATCH (n) DETACH DELETE n;

UNWIND split($data, '\n') AS line
WITH split(line, ": ") AS line
WITH line[0] AS name, split(line[1], " ") AS says
WHERE size (says) = 1
WITH name, toInteger(says[0]) AS value
MERGE (m:Monkey {name:name})
    SET m.value = value;

UNWIND split($data, '\n') AS line
WITH split(line, ": ") AS line
WITH line[0] AS name, split(line[1], " ") AS says
WHERE size (says) = 3
WITH name, says[0] AS left_monkey, says[2] AS right_monkey, says [1] AS op
MERGE (m:Monkey {name:name})
    SET m.op = op
MERGE (l:Monkey {name:left_monkey})
MERGE (r:Monkey {name:right_monkey})
CREATE (m)-[:LEFT]->(l)
CREATE (m)-[:RIGHT]->(r);

MATCH (m:Monkey {name:"root"})
  SET m.op = "=", m.value = true;
MATCH (m:Monkey {name:"humn"})
  REMOVE m.value ;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (l:Monkey)<-[:LEFT]-(m:Monkey)-[:RIGHT]->(r:Monkey)
  WHERE l.value IS NOT NULL
  AND m.value IS NULL
  AND r.value IS NOT NULL
  WITH m, CASE m.op
    WHEN '+' THEN l.value + r.value
    WHEN '-' THEN l.value - r.value
    WHEN '*' THEN l.value * r.value
    WHEN '/' THEN l.value / r.value
  END AS number
  SET m.value = number
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  WITH COUNT {(m:Monkey WHERE m.value IS NULL)} AS limit
  WITH CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "=", value: true})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NOT NULL
    AND m.value IS NOT NULL
    AND r.value IS NULL
    SET r.value = l.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "=", value: true})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NULL
    AND m.value IS NOT NULL
    AND r.value IS NOT NULL
    SET l.value = r.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "+"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NOT NULL
    AND m.value IS NOT NULL
    AND r.value IS NULL
    SET r.value = m.value - l.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "+"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NULL
    AND m.value IS NOT NULL
    AND r.value IS NOT NULL
    SET l.value = m.value - r.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "-"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NOT NULL
    AND m.value IS NOT NULL
    AND r.value IS NULL
    SET r.value = l.value - m.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "-"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NULL
    AND m.value IS NOT NULL
    AND r.value IS NOT NULL
    SET l.value = m.value + r.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "/"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NOT NULL
    AND m.value IS NOT NULL
    AND r.value IS NULL
    SET r.value = l.value / m.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "/"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NULL
    AND m.value IS NOT NULL
    AND r.value IS NOT NULL
    SET l.value = m.value * r.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "*"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NOT NULL
    AND m.value IS NOT NULL
    AND r.value IS NULL
    SET r.value = m.value / l.value
  }
  CALL {
    MATCH (l:Monkey)<-[:LEFT]-(m:Monkey {op: "*"})-[:RIGHT]->(r:Monkey)
    WHERE l.value IS NULL
    AND m.value IS NOT NULL
    AND r.value IS NOT NULL
    SET l.value = m.value / r.value
  }
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (m:Monkey {name:"humn"}) RETURN m.value AS part2;
