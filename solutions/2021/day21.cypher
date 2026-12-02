// Advent of Code 2021 - Day 21: Dirac Dice  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/21
// Part 1 only, as in the original: the game is a :State automaton whose nodes carry their Cypher code,
// run by apoc.periodic.commit + apoc.cypher.doIt(s.code). Relate has no dynamic Cypher: the states and
// their code strings are kept as data, and the loop dispatches on the state name to the same code
// inlined as conditional CALL subqueries (player1_1/1_2 and player2_1/2_2 share their code).

CREATE CONSTRAINT dice_face_num IF NOT EXISTS FOR (n:DiceFace) REQUIRE (n.number) IS NODE KEY;

MATCH (n) DETACH DELETE n;

CREATE (n0:State:Initial {name: "player1_1", code:
"MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)-[:NEXT]->(next:State)
SET mem.pos_1 =  1+(mem.pos_1 + mem.dice -1 )%10
SET mem.count_throw = mem.count_throw + 1
SET mem.dice = 1 + (mem.dice + 1 -1)%100
DELETE hs
CREATE (mem)-[:HAS_STATE]->(next)
RETURN 1 AS limit"
})-[:NEXT]->(:State {name: "player1_2", code:
"MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)-[:NEXT]->(next:State)
SET mem.pos_1 =  1+(mem.pos_1 + mem.dice -1 )%10
SET mem.count_throw = mem.count_throw + 1
SET mem.dice = 1 + (mem.dice + 1 -1)%100
DELETE hs
CREATE (mem)-[:HAS_STATE]->(next)
RETURN 1 AS limit"
})-[:NEXT]->(n2:State {name: "player1_3", code:
"MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)
WITH mem, hs, curr, 1 + (mem.pos_1 + mem.dice -1 )%10 AS new_pos
WITH mem, hs, curr, new_pos, new_pos + mem.score_1 AS new_score
SET mem.pos_1 =  new_pos
SET mem.score_1 = new_score
SET mem.count_throw = mem.count_throw + 1
SET mem.dice = 1 + (mem.dice + 1 -1)%100
WITH curr, new_score, hs, mem
MATCH (curr)-[:NEXT {game_over: new_score >= 1000}]->(next:State)
DELETE hs
CREATE (mem)-[:HAS_STATE]->(next)
RETURN 1 AS limit"
})-[:NEXT {game_over: false}]->(:State {name: "player2_1", code:
"MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)-[:NEXT]->(next:State)
SET mem.pos_2 =  1 + (mem.pos_2 + mem.dice - 1)%10
SET mem.count_throw = mem.count_throw + 1
SET mem.dice = 1 + (mem.dice + 1 -1)%100
DELETE hs
CREATE (mem)-[:HAS_STATE]->(next)
RETURN 1 AS limit"
})-[:NEXT]->(:State {name: "player2_2", code:
"MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)-[:NEXT]->(next:State)
SET mem.pos_2 =  1 + (mem.pos_2 + mem.dice -1 )%10
SET mem.count_throw = mem.count_throw + 1
SET mem.dice = 1 + (mem.dice + 1 -1)%100
DELETE hs
CREATE (mem)-[:HAS_STATE]->(next)
RETURN 1 AS limit"
})-[:NEXT]->(n5:State {name: "player2_3", code:
"MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)
WITH mem, hs, curr, 1 + (mem.pos_2 + mem.dice - 1)%10 AS new_pos
WITH mem, hs, curr, new_pos, new_pos + mem.score_2 AS new_score
SET mem.pos_2 =  new_pos
SET mem.score_2 = new_score
SET mem.count_throw = mem.count_throw + 1
SET mem.dice = 1 + (mem.dice + 1 -1)%100
WITH curr, new_score, hs, mem
MATCH (curr)-[:NEXT {game_over: new_score >= 1000}]->(next:State)
DELETE hs
CREATE (mem)-[:HAS_STATE]->(next)
RETURN 1 AS limit"
})-[:NEXT {game_over: false}]->(n0)<-[:HAS_STATE]-(:Memory {score_1: 0, score_2: 0, count_throw: 0, game_over: false}),
(n2)-[:NEXT {game_over: true}]->(:State:Terminal {name: "game_over", code:
"MATCH (mem:Memory) SET mem.game_over = true
RETURN 0 AS limit"
})<-[:NEXT {game_over: true}]-(n5);

// (LOAD CSV -> split($data))
UNWIND split($data, '\n') AS line
WITH toInteger(split(line, '')[-1]) AS init
WITH collect(init) AS inits
MATCH (mem:Memory)
SET mem.pos_1 = inits[0]
SET mem.pos_2 = inits[1]
SET mem.dice = 1;

// (apoc.periodic.commit + apoc.cypher.doIt(s.code) -> fixed-point loop dispatching on s.name;
//  the game_over code returns limit 0, which stopped the original loop: here the next step fails with 1/0)
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (mem:Memory)-[:HAS_STATE]->(s:State)
  WITH s.name AS name, mem.game_over AS game_over
  CALL (name) {
    FILTER name IN ["player1_1", "player1_2"]
    MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)-[:NEXT]->(next:State)
    SET mem.pos_1 =  1+(mem.pos_1 + mem.dice -1 )%10
    SET mem.count_throw = mem.count_throw + 1
    SET mem.dice = 1 + (mem.dice + 1 -1)%100
    DELETE hs
    CREATE (mem)-[:HAS_STATE]->(next)
  }
  CALL (name) {
    FILTER name = "player1_3"
    MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)
    WITH mem, hs, curr, 1 + (mem.pos_1 + mem.dice -1 )%10 AS new_pos
    WITH mem, hs, curr, new_pos, new_pos + mem.score_1 AS new_score
    SET mem.pos_1 =  new_pos
    SET mem.score_1 = new_score
    SET mem.count_throw = mem.count_throw + 1
    SET mem.dice = 1 + (mem.dice + 1 -1)%100
    WITH curr, new_score, hs, mem
    MATCH (curr)-[:NEXT {game_over: new_score >= 1000}]->(next:State)
    DELETE hs
    CREATE (mem)-[:HAS_STATE]->(next)
  }
  CALL (name) {
    FILTER name IN ["player2_1", "player2_2"]
    MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)-[:NEXT]->(next:State)
    SET mem.pos_2 =  1 + (mem.pos_2 + mem.dice - 1)%10
    SET mem.count_throw = mem.count_throw + 1
    SET mem.dice = 1 + (mem.dice + 1 -1)%100
    DELETE hs
    CREATE (mem)-[:HAS_STATE]->(next)
  }
  CALL (name) {
    FILTER name = "player2_3"
    MATCH (mem:Memory)-[hs:HAS_STATE]->(curr:State)
    WITH mem, hs, curr, 1 + (mem.pos_2 + mem.dice - 1)%10 AS new_pos
    WITH mem, hs, curr, new_pos, new_pos + mem.score_2 AS new_score
    SET mem.pos_2 =  new_pos
    SET mem.score_2 = new_score
    SET mem.count_throw = mem.count_throw + 1
    SET mem.dice = 1 + (mem.dice + 1 -1)%100
    WITH curr, new_score, hs, mem
    MATCH (curr)-[:NEXT {game_over: new_score >= 1000}]->(next:State)
    DELETE hs
    CREATE (mem)-[:HAS_STATE]->(next)
  }
  CALL (name) {
    FILTER name = "game_over"
    MATCH (mem:Memory) SET mem.game_over = true
  }
  RETURN CASE WHEN game_over THEN 1/0 ELSE 1 END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

// (apoc.coll.min -> coll.min)
MATCH (mem:Memory)
RETURN mem.count_throw * coll.min([mem.score_1, mem.score_2]) AS part1;
