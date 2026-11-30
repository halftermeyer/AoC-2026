// Advent of Code 2025 - Day 8  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/8
// @example-params {iter: 10}
// @params {iter: 1000}

CREATE POINT INDEX jbox_point_index IF NOT EXISTS
FOR (j:JBox) ON (j.pos);

CYPHER 25
LET points = [row IN split($data, '\n') | [coord IN split(row, ',')| toInteger(coord)]]
LET points_point = [xyz_t IN points | point({x:xyz_t[0], y:xyz_t[1], z:xyz_t[2]})]
UNWIND points_point AS jbox_pos
CREATE (:JBox {pos: jbox_pos});

CYPHER 25
MATCH (jb1:JBox), (jb2:JBox)
WHERE elementId(jb1) < elementId(jb2)
ORDER BY point.distance(jb1.pos, jb2.pos) ASC
LIMIT $iter
CALL (jb1, jb2){
MATCH (jb1)-[:SAME_CC_AS]->*(root1)
  WHERE NOT EXISTS {(root1)-[:SAME_CC_AS]->()}
MATCH (jb2)-[:SAME_CC_AS]->*(root2)
  WHERE NOT EXISTS {(root2)-[:SAME_CC_AS]->()}
  CALL (root1, root2) {
    WHEN root1 <> root2 THEN {
      CREATE (root1)-[:SAME_CC_AS]->(root2)
    }
  }
};

MATCH (jb:JBox)-[:SAME_CC_AS]->*(root)
WHERE NOT EXISTS {(root)-[:SAME_CC_AS]->()}
WITH root, count(jb) AS cc_size
ORDER BY cc_size DESC LIMIT 3
RETURN reduce(acc=1, s IN collect(cc_size) | acc*s) AS part1;

CYPHER 25
MATCH (jb1:JBox), (jb2:JBox)
WHERE elementId(jb1) < elementId(jb2)
ORDER BY point.distance(jb1.pos, jb2.pos) ASC
CALL (jb1, jb2){
  WHEN COUNT {
      MATCH (cc:JBox) WHERE NOT EXISTS {(cc)-[:SAME_CC_AS]->()}
    } = 1
    THEN {
      CREATE (:X {err_prop: 1/0})
    }
    ELSE {
      MERGE (xs:LastXsSeen)
        SET xs.x1 = toInteger(jb1.pos.x), xs.x2 = toInteger(jb2.pos.x)
      MATCH (jb1)-[:SAME_CC_AS]->*(root1)
        WHERE NOT EXISTS {(root1)-[:SAME_CC_AS]->()}
      MATCH (jb2)-[:SAME_CC_AS]->*(root2)
        WHERE NOT EXISTS {(root2)-[:SAME_CC_AS]->()}
      CALL (root1, root2) {
          WHEN root1 <> root2 THEN {
            CREATE (root1)-[:SAME_CC_AS]->(root2)
          }
        }
      }
    } IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  RETURN count(*) AS _
  
  NEXT  

  MATCH (xs:LastXsSeen)
  RETURN xs.x1 * xs.x2 AS part2;
