// Advent of Code 2021 - Day 18: Snailfish  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/18
// Part 1 only, as in the original: day18.cypher drives load_number.cypher, merge_2_first_trees.cypher,
// reduce.cypher, explode.cypher and split.cypher through nested apoc.periodic.commit +
// apoc.cypher.runFile. A number is the DFS-ordered linked list of its regular numbers (DFS_NEXT),
// each labelled with its tree path (DFSLabel, '0' = left, '1' = right).
// CALL IN TRANSACTIONS cannot nest, so the nested loops become:
//   - loading: one CALL IN TRANSACTIONS row per line, the statements of load_number.cypher as
//     consecutive CALL subqueries;
//   - adding + reducing: ONE fixed-point loop whose step does the first applicable action, in the
//     original's priority (explode while possible, else split one, else merge the next tree), the
//     statements of each file again as consecutive CALL subqueries.

CREATE INDEX number_id IF NOT EXISTS FOR (n:Number) ON (n.id);
CREATE INDEX number_depth IF NOT EXISTS FOR (n:Number) ON (n.depth);
CREATE INDEX number_dfslabel IF NOT EXISTS FOR (n:Number) ON (n.DFSLabel);

MATCH (n) DETACH DELETE n;

// (LOAD CSV FIELDTERMINATOR '#' + linenumber() -> split($data) + index)
CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS ix
WITH lines[ix] AS line, ix + 1 AS order
CREATE (:Line:Unprocessed {line: line, order:order});

// build number trees (load_number.cypher, once per line)
// apoc.cypher.run("RETURN " + line) evaluated the line as a Cypher list literal: no eval in Relate, so
// the line is scanned instead into its leaves [path, value]; a tree node is then an INTEGER (a leaf),
// a LIST (a proper prefix of a leaf path) or NULL (apoc.meta.type of the chunk the original extracted).
CYPHER 25
MATCH (lineNode:Line:Unprocessed)
WITH lineNode ORDER BY lineNode.order
CALL (lineNode) {
  WITH lineNode.line AS line, lineNode.order AS order, lineNode
  REMOVE lineNode:Unprocessed
  CREATE (root:Number:Root:Building {depth:0, path: [], id: order, from_id: order})
  WITH line, order
  FOREACH (i1 IN [0,1] |
      CREATE (n:Number:Building {depth:1, path: [i1], id: order, from_id: order})
      FOREACH (i2 IN [0,1] |
          CREATE (n:Number:Building {depth:2, path: [i1, i2], id: order, from_id: order})
          FOREACH (i3 IN [0,1] |
              CREATE (n:Number:Building {depth:3, path: [i1, i2, i3], id: order, from_id: order})
              FOREACH (i4 IN [0,1] |
                  CREATE (n:Number:Building {depth:4, path: [i1, i2, i3, i4], id: order, from_id: order})
              )
          )
      )
  )
  WITH line, order
  WITH reduce(st = {path: [], leaves: []}, ch IN split(line, '') |
      CASE ch
        WHEN '[' THEN {path: st.path + [0], leaves: st.leaves}
        WHEN ',' THEN {path: st.path[..-1] + [1], leaves: st.leaves}
        WHEN ']' THEN {path: st.path[..-1], leaves: st.leaves}
        ELSE {path: st.path, leaves: st.leaves + [[st.path, toInteger(ch)]]}
      END).leaves AS leaves
  MATCH (n:Number:Building)
  WITH [l IN leaves WHERE l[0] = n.path | l[1]] AS literal,
       any(l IN leaves WHERE size(l[0]) > size(n.path) AND l[0][..size(n.path)] = n.path) AS is_list, n
  WITH CASE WHEN size(literal) > 0 THEN "INTEGER" WHEN is_list THEN "LIST" ELSE "NULL" END AS t,
       literal[0] AS chunk, n
  // (apoc.create.addLabels + apoc.text.capitalize -> dynamic label)
  SET n:$(left(t, 1) + toLower(substring(t, 1)))
  SET n.val = CASE t = "INTEGER" WHEN true THEN chunk ELSE null END
  WITH count(*) AS _
  CALL {
    MATCH (n:Building:Null) DETACH DELETE n
  }
  CALL {
    MATCH (n:Building:Number)
    WHERE NOT n:Root
    MATCH (father:Building:Number {path: n.path[0..-1]})
    MERGE (father)-[:HAS_CHILD {side: n.path[-1]}]->(n)
  }
  CALL {
    MATCH (n:Building:Integer)
    SET n.DFSLabel = reduce(l = "", i IN n.path | l+i)
  }
  // (apoc.coll.pairsMin -> list comprehension)
  CALL {
    MATCH (n:Building:Integer)
    WITH n ORDER BY n.DFSLabel
    WITH collect(n) AS literals
    WITH [i IN range(0, size(literals) - 2) | [literals[i], literals[i + 1]]] AS pairs
    UNWIND pairs AS pair
    WITH pair[0] AS prev, pair[1] AS next
    MERGE (prev)-[:DFS_NEXT]->(next)
  }
  CALL {
    MATCH (n:Number:List) DETACH DELETE n
  }
  CALL {
    MATCH (n:Building) REMOVE n:Building
  }
} IN TRANSACTIONS OF 1 ROW
RETURN count(*) AS lines;

// add trees + reduce (one fixed-point loop, see the header)
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  WITH
    EXISTS {
      MATCH (n0)-[r:DFS_NEXT]->(n1)
      WHERE substring(n0.DFSLabel, 0, size(n0.DFSLabel)-1)= substring(n1.DFSLabel, 0, size(n1.DFSLabel)-1)
      AND n0.id = 1
      AND size(n0.DFSLabel) = 5
    } AS can_explode,
    EXISTS { MATCH (n:Number) WHERE n.id = 1 AND n.val >= 10 } AS can_split,
    EXISTS { MATCH (n:Number) WHERE n.id <> 1 } AS can_merge
  WITH CASE WHEN can_explode THEN "explode" WHEN can_split THEN "split"
            WHEN can_merge THEN "merge" ELSE "done" END AS action
  // explode.cypher
  CALL (action) {
    FILTER action = "explode"
    MATCH (n0)-[r:DFS_NEXT]->(n1)
    WHERE substring(n0.DFSLabel, 0, size(n0.DFSLabel)-1)= substring(n1.DFSLabel, 0, size(n1.DFSLabel)-1)
    AND n0.id = 1
    AND size(n0.DFSLabel) = 5
    WITH n0, n1 ORDER BY n0.DFSLabel LIMIT 1
    MERGE (n0)-[:DFS_NEXT]->(mid:Number:Middle {DFSLabel: substring(n0.DFSLabel, 0, size(n0.DFSLabel)-1), val: 0, id: n0.id})-[:DFS_NEXT]->(n1)
    SET n0:ToExplode0:ToExplode
    SET n1:ToExplode1:ToExplode
    WITH count(*) AS _
    CALL {
      MATCH (prev:Number)-[:DFS_NEXT]->(n0:Number:ToExplode0)-[:DFS_NEXT]->(mid:Number:Middle)
      SET prev.val = prev.val + n0.val
      MERGE (prev)-[:DFS_NEXT]->(mid)
    }
    CALL {
      MATCH (next:Number)<-[:DFS_NEXT]-(n1:Number:ToExplode1)<-[:DFS_NEXT]-(mid:Number:Middle)
      SET next.val = next.val + n1.val
      MERGE (mid)-[:DFS_NEXT]->(next)
    }
    CALL {
      MATCH (n:ToExplode)
      DETACH DELETE n
    }
    CALL {
      MATCH (n:Middle)
      REMOVE n:Middle
    }
  }
  // split.cypher
  CALL (action) {
    FILTER action = "split"
    MATCH (n:Number)
    WHERE n.id= 1
    AND n.val >= 10
    WITH n ORDER BY n.DFSLabel
    LIMIT 1
    SET n:ToSplit
    WITH n, n.val/2 AS val0, CASE n.val%2=0 WHEN true THEN n.val/2 ELSE 1+n.val/2 END AS val1
    CREATE (c0:Number:Integer:Split:Split0 {id: n.id,  DFSLabel: n.DFSLabel + "0", val: val0})
    CREATE (c1:Number:Integer:Split:Split1 {id: n.id,  DFSLabel: n.DFSLabel + "1", val: val1})
    MERGE (c0)-[:DFS_NEXT]-(c1)
    WITH count(*) AS _
    CALL {
      MATCH (prev)-[r:DFS_NEXT]->(n:ToSplit), (s0:Split0)
      WHERE NOT prev:ToSplit
      MERGE (prev)-[:DFS_NEXT]->(s0)
      DELETE r
    }
    CALL {
      MATCH (next)<-[r:DFS_NEXT]-(n:ToSplit), (s1:Split1)
      WHERE NOT next:ToSplit
      MERGE (s1)-[:DFS_NEXT]->(next)
      DELETE r
    }
    CALL {
      MATCH (n:Split)
      REMOVE n:Split:Split0:Split1
    }
    CALL {
      MATCH (n:ToSplit)
      DETACH DELETE n
    }
  }
  // merge_2_first_trees.cypher (Neo4j 4 EXISTS((pattern)) -> EXISTS { })
  CALL (action) {
    FILTER action = "merge"
    MATCH (n:Number)
    WITH DISTINCT (n.id) AS id, collect(n) AS _forget ORDER BY id LIMIT 2
    WITH collect(id) AS ids
    WITH ids
    MATCH (n:Number)
    WHERE n.id IN ids
    SET n.DFSLabel = CASE n.id = ids[0] WHEN true THEN "0" ELSE "1" END + n.DFSLabel
    WITH ids, collect(n) AS _forget
    MATCH (tail0:Number), (head1:Number)
    WHERE tail0.id = ids[0]
    AND head1.id = ids[1]
    AND NOT EXISTS { (tail0)-[:DFS_NEXT]->() }
    AND NOT EXISTS { (head1)<-[:DFS_NEXT]-() }
    MERGE (tail0)-[:DFS_NEXT]->(head1)
    WITH ids
    MATCH (n:Number)
    WHERE n.id = ids[1]
    SET n.id = ids[0]
  }
  RETURN CASE action WHEN "done" THEN 1/0 ELSE action END AS action
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

// COMPUTE MAGNITUDE (apoc.text.occurences -> size difference after replace; the original's
// parentheses were unbalanced)
MATCH (n:Number)
WITH n.val * 3^(size(n.DFSLabel) - size(replace(n.DFSLabel, "0", ""))) * 2^(size(n.DFSLabel) - size(replace(n.DFSLabel, "1", ""))) AS magnitude
RETURN toInteger(sum(magnitude)) AS part1;
