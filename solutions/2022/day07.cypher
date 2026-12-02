// Advent of Code 2022 - Day 7: No Space Left On Device  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/7
// Port: LOAD CSV + linenumber() -> UNWIND range over split($data, '\n'); apoc.nodes.link -> UNWIND range + CREATE;
// apoc.periodic.commit -> fixed-point loop. The original generated one Cypher statement per terminal line
// (cypherCode, kept on the nodes) and ran the script with apoc.cypher.runMany: Cypher cannot run Cypher text,
// so each TerminalLine also records an op + argument and a fixed-point loop replays the lines in order,
// one per transaction, dispatching with CALL { WHEN ... }  (same statements as the generated code).
// The original's quirks are kept: the debug query on the misspelled :Directorory label, and the
// `NOT line IN ["$ cd /", "cd .."]` filter that also turns "$ cd .." into a no-op cd into a dir named "..".

MATCH (n) DETACH DELETE n;

CREATE CONSTRAINT dir_name_path IF NOT EXISTS
FOR (d:Directory) REQUIRE (d.name, d.path) IS NODE KEY;

CREATE CONSTRAINT file_name_path IF NOT EXISTS
FOR (f:File) REQUIRE (f.name, f.path) IS NODE KEY;

MERGE (:Directory:Current:Root {name: "/", path:"/"});

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS n
WITH n, lines[n-1] AS line
WHERE line =~'\$ cd .*' AND line <> "$ cd /"
MATCH (:Directorory)
RETURN n, line;

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS n
WITH n, lines[n-1] AS line
WHERE line = "$ cd /"
WITH "MATCH (cur:Directory),(root:Directory:Root)
REMOVE cur:Current
SET root:Current;" AS cypherCode, n, line AS bashCode
CREATE (:TerminalLine {n:n, cypherCode: cypherCode, bashCode: bashCode, op: 'root'});

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS n
WITH n, lines[n-1] AS line
WHERE line = "$ cd .."
WITH "MATCH (new_cur:Directory)-[:CONTAINS]->(cur:Directory:Current)
REMOVE cur:Current
SET new_cur:Current;" AS cypherCode, n, line AS bashCode
CREATE (:TerminalLine {n:n, cypherCode: cypherCode, bashCode: bashCode, op: 'up'});

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS n
WITH n, lines[n-1] AS line
WHERE line STARTS WITH '$ cd ' AND NOT line IN ["$ cd /", "cd .."]
WITH substring(line, 5) AS name, n, line AS bashCode
WITH "MATCH (cur:Directory:Current)-[:CONTAINS]->(new_cur:Directory {name: '"+name+"'})
REMOVE cur:Current
SET new_cur:Current;" AS cypherCode, n, bashCode, name
CREATE (:TerminalLine {n:n, cypherCode: cypherCode, bashCode: bashCode, op: 'cd', name: name});

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS n
WITH n, lines[n-1] AS line
WHERE line STARTS WITH 'dir '
WITH substring(line, 4) AS name, n, line AS bashCode
WITH "MATCH (cur:Directory:Current)
MERGE (new:Directory {name:'"+name+"', path: cur.path+'"+name+"/'})
MERGE (cur)-[:CONTAINS]->(new);" AS cypherCode, n, bashCode, name
CREATE (:TerminalLine {n:n, cypherCode: cypherCode, bashCode: bashCode, op: 'dir', name: name});

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(1, size(lines)) AS n
WITH n, lines[n-1] AS bash_line
WHERE bash_line=~ "[0-9].*"
WITH split(bash_line," ") AS line, n, bash_line
WITH toInteger(line[0]) AS fileSize, line[1] AS name, n, bash_line
WITH "MATCH (cur:Directory:Current)
MERGE (new:File {name:'"+name+"', path: cur.path+'"+name+"', size:"+fileSize+"})
MERGE (cur)-[:CONTAINS]->(new);" AS cypherCode, n, bash_line AS bashCode, name, fileSize
CREATE (:TerminalLine {n:n, cypherCode: cypherCode, bashCode: bashCode, op: 'file', name: name, size: fileSize});

MATCH (l:TerminalLine)
WITH l.n AS n, l
ORDER BY n
WITH collect(l) AS lines
UNWIND range(0, size(lines)-2) AS i
WITH lines[i] AS a, lines[i+1] AS b
CREATE (a)-[:NEXT]->(b);

// apoc.cypher.runMany(script) -> replay the lines in order, one per transaction
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  OPTIONAL MATCH (tl:TerminalLine WHERE tl.done IS NULL)
  WITH tl ORDER BY tl.n LIMIT 1
  CALL (tl) {
    WHEN tl.op = 'root' THEN {
      MATCH (cur:Directory),(root:Directory:Root)
      REMOVE cur:Current
      SET root:Current
    }
    WHEN tl.op = 'up' THEN {
      MATCH (new_cur:Directory)-[:CONTAINS]->(cur:Directory:Current)
      REMOVE cur:Current
      SET new_cur:Current
    }
    WHEN tl.op = 'cd' THEN {
      MATCH (cur:Directory:Current)-[:CONTAINS]->(new_cur:Directory {name: tl.name})
      REMOVE cur:Current
      SET new_cur:Current
    }
    WHEN tl.op = 'dir' THEN {
      MATCH (cur:Directory:Current)
      MERGE (new:Directory {name: tl.name, path: cur.path + tl.name + '/'})
      MERGE (cur)-[:CONTAINS]->(new)
    }
    WHEN tl.op = 'file' THEN {
      MATCH (cur:Directory:Current)
      MERGE (new:File {name: tl.name, path: cur.path + tl.name, size: tl.size})
      MERGE (cur)-[:CONTAINS]->(new)
    }
  }
  SET tl.done = true
  RETURN CASE WHEN tl IS NULL THEN 1/0 ELSE 1 END AS result
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS replayed_lines;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (d:Directory)-[:CONTAINS]->(child)
  WHERE d.size IS null
  WITH d, collect(child) AS children
  WHERE none(child IN children WHERE child.size IS NULL)
  UNWIND children AS child
  WITH d, child.size AS child_size
  WITH d, sum(child_size) AS dir_size
  SET d.size = dir_size
  WITH count(d) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS size_rounds;

MATCH (d:Directory WHERE d.size <= 100000)
RETURN sum (d.size) AS part1;

MATCH (d:Root)
WITH 30000000 - (70000000 - d.size) AS to_free
MATCH (d:Directory WHERE d.size >= to_free)
WITH d.path AS path, d.size AS size
ORDER BY size
LIMIT 1
RETURN size AS part2;
