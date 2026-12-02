// Advent of Code 2022 - Day 20: Grove Positioning System  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/20
// Port: LOAD CSV + linenumber() -> split($data, '\n') + range; apoc.nodes.link -> UNWIND range + CREATE;
// apoc.periodic.commit(apoc.cypher.runMany(3 phases)) -> fixed-point loop whose body runs the phases as
// sequential CALL {} blocks. apoc.path.expandConfig(start, {relationshipFilter: relType + ">", minLevel: dist,
// maxLevel: dist, uniqueness: "NONE"}) (walk exactly dist hops, up to 4,999 on the real input) -> a :Walker
// label moved in chunks of at most 250 hops with -[rs:NEXT*1..250]-> WHERE size(rs) = step (one block per
// direction): Relate caps paths at 2,000 hops (500 in the browser). Same for the final 1000/2000/3000 walks,
// taken modulo the cycle length (uniqueness NONE let the original go round the cycle; a walk here may not
// repeat a relationship). The loop tests "no Current number left" first, and phase 3 drops :Current from the
// last number (see findings: the 1/0 loop rolls back the round that returns 0, periodic.commit commits it).
// The original has no part 2.
// Part 2 (new): 10 rounds x 5,000 moves of 3 phases each is too slow in the graph loop, so the order is a list
// of number ids in one reduce: find the id (coll.indexOf), cut it out, insert it (value mod n - 1) further on.

MATCH (n) DETACH DELETE n;

UNWIND range(0, size(split($data, '\n'))-1) AS initPos
WITH toInteger(split($data, '\n')[initPos]) AS num, initPos
WITH sign(num) AS sign, abs(num) AS absVal, num, initPos
CREATE (n:Number)
    SET n.num = num, n.initPos = initPos, n.absVal = absVal, n.sign = sign
CREATE (t:PosToken {pos: initPos})
CREATE (n)-[:HAS_TOKEN]->(t);

MATCH (n:Number)
WITH n, n.initPos AS pos ORDER BY pos
WITH collect(n) AS nums
UNWIND range(0, size(nums)-2) AS i
WITH nums[i] AS a, nums[i+1] AS b
CREATE (a)-[:NEXT]->(b);

MATCH (first:Number WHERE NOT EXISTS {()-[:NEXT]->(first)})
SET first:Current;

MATCH (t:PosToken)
WITH t, t.pos AS pos ORDER BY pos
WITH collect(t) AS tokens
UNWIND range(0, size(tokens)-2) AS i
WITH tokens[i] AS a, tokens[i+1] AS b
CREATE (a)-[:NEXT]->(b);

MATCH (first:PosToken WHERE NOT EXISTS {()-[:NEXT]->(first)})
MATCH (last:PosToken WHERE NOT EXISTS {(last)-[:NEXT]->()})
CREATE (last)-[:NEXT]->(first);

MATCH (a:PosToken)-[r:NEXT]->(b:PosToken)
CREATE (b)-[:PREVIOUS]->(a);

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  WITH COUNT {(:Number&Current)} AS todo
  WITH CASE WHEN todo = 0 THEN 1/0 ELSE todo END AS todo
  // phase 1
  CALL {
    MATCH (n:Number&Current)-[:HAS_TOKEN]->(t:PosToken)
    MATCH (prev_t)-[r1:NEXT]->(t)-[r2:NEXT]->(next_t)
    DETACH DELETE t
    CREATE (prev_t)-[:NEXT]->(next_t)
    CREATE (next_t)-[:PREVIOUS]->(prev_t)
    SET prev_t:StartTokenPos
    SET next_t:StartTokenNeg
  }
  // phase 2
  CALL {
    MATCH (:Number) WITH count(*) AS numnum
    MATCH (n:Number&Current), (start_t_pos:StartTokenPos), (start_t_neg:StartTokenNeg)
    WITH n, abs(n.num)%(numnum-1) AS length, n.sign AS sign, start_t_pos, start_t_neg, numnum
    WITH *,
    CASE
      WHEN sign >= 0
        THEN length
        ELSE length + 1
    END AS dist,
      CASE
        WHEN sign >= 0
          THEN start_t_pos
          ELSE start_t_neg
      END AS start_t
    SET start_t:Walker, n.left = dist
  }
  // apoc.path.expandConfig(start_t, {relationshipFilter: relType + ">", minLevel: dist, maxLevel: dist})
  UNWIND range(1, COUNT {(:Number)} / 250 + 1) AS chunk
  CALL (chunk) {
    MATCH (n:Number&Current WHERE n.left > 0 AND n.sign >= 0), (w:Walker)
    WITH n, w, CASE WHEN n.left >= 250 THEN 250 ELSE n.left END AS step
    MATCH (w)-[rs:NEXT*1..250]->(t)
    WHERE size(rs) = step
    REMOVE w:Walker
    SET t:Walker, n.left = n.left - step
  }
  CALL (chunk) {
    MATCH (n:Number&Current WHERE n.left > 0 AND n.sign < 0), (w:Walker)
    WITH n, w, CASE WHEN n.left >= 250 THEN 250 ELSE n.left END AS step
    MATCH (w)-[rs:PREVIOUS*1..250]->(t)
    WHERE size(rs) = step
    REMOVE w:Walker
    SET t:Walker, n.left = n.left - step
  }
  WITH todo, count(*) AS chunks
  CALL {
    MATCH (n:Number&Current), (target:Walker), (start_t_pos:StartTokenPos), (start_t_neg:StartTokenNeg)
    MATCH (target)-[target_r_next:NEXT]->(next_target:PosToken)
    MATCH (target)<-[target_r_prev:PREVIOUS]-(next_target)
    WITH *, target_r_next, target_r_prev, next_target
    DELETE target_r_next
    DELETE target_r_prev
    CREATE (new_t:PosToken)
    CREATE (target)-[:NEXT]->(new_t)
    CREATE (target)<-[:PREVIOUS]-(new_t)
    CREATE (new_t)-[:NEXT]->(next_target)
    CREATE (new_t)<-[:PREVIOUS]-(next_target)
    CREATE (n)-[:HAS_TOKEN]->(new_t)
    REMOVE target:Walker
    REMOVE start_t_pos:StartTokenPos
    REMOVE start_t_neg:StartTokenNeg
  }
  //phase 3
  CALL {
    MATCH (n:Number&Current)
    REMOVE n:Current
    WITH n
    MATCH (n)-[:NEXT]->(next_n:Number)
    SET next_n:Current
  }
  RETURN todo AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS mixed;

CYPHER 25
MATCH (t:PosToken) WITH count(t) AS size
MATCH (p:PosToken)<-[:HAS_TOKEN]-(n:Number WHERE n.num=0)
UNWIND [1000, 2000, 3000] AS dist
CALL (p, dist, size) {
  SET p:Walker
  WITH dist % size AS left
  UNWIND range(0, left / 250) AS chunk
  CALL (chunk, left) {
    MATCH (w:Walker)
    WITH w, CASE WHEN left - chunk * 250 >= 250 THEN 250 ELSE left - chunk * 250 END AS step
    MATCH (w)-[rs:NEXT*1..250]->(t)
    WHERE size(rs) = step
    REMOVE w:Walker
    SET t:Walker
  }
  WITH count(*) AS chunks
  MATCH (target:Walker)
  REMOVE target:Walker
  RETURN target
}
MATCH (target)<-[:HAS_TOKEN]-(num:Number)
RETURN sum(num.num) AS part1;

// Part 2
CYPHER 25
LET vals = [l IN split($data, '\n') WHERE size(l) > 0 | toInteger(l) * 811589153]
LET n = size(vals)
LET ord = reduce(o = range(0, n - 1), step IN range(0, 10 * n - 1) |
  reduce(z = null, i IN [coll.indexOf(o, step % n)] |
    reduce(z2 = null, np IN [((i + vals[step % n]) % (n - 1) + n - 1) % (n - 1)] |
      reduce(z3 = null, rest IN [o[0..i] + o[i + 1..]] | rest[0..np] + [step % n] + rest[np..]))))
LET z = coll.indexOf(ord, coll.indexOf(vals, 0))
RETURN reduce(a = 0, k IN [1000, 2000, 3000] | a + vals[ord[(z + k) % n]]) AS part2;
