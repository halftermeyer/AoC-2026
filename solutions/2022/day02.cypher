// Advent of Code 2022 - Day 2: Rock Paper Scissors  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/2
// Port: LOAD CSV -> UNWIND split($data, '\n'). The original part 2 summed a.val on :ANSWER
// relationships that never got a val (null): the outcome score (0 / 3 / 6) is added to the MERGE keys here.

CREATE (r:Gesture {name:"Rock", opp_key: "A", my_key: "X", val:1})-[:BEATS]->
  (s:Gesture {name:"Scissors", opp_key: "C", my_key: "Z", val:3})-[:BEATS]->
    (p:Gesture {name:"Paper", opp_key: "B", my_key: "Y", val:2})-[:BEATS]->(r);

UNWIND split($data, '\n') AS line
WITH split(line, " ") AS line
WITH line [0] AS opp_move, line [1] AS my_move
MATCH (opp_g:Gesture WHERE opp_g.opp_key = opp_move), (my_g:Gesture WHERE my_g.my_key = my_move)
WITH
    opp_g,
    my_g,
    EXISTS {(opp_g)-[:BEATS]->(my_g)} AS loss,
    EXISTS {(opp_g)<-[:BEATS]-(my_g)} AS won,
    id(opp_g) = id(my_g) AS draw
WITH
    0 AS loss_score,
    CASE draw WHEN true THEN 3 ELSE 0 END AS draw_score,
    CASE won WHEN true THEN 6 ELSE 0 END AS won_score,
    my_g.val AS shape_score
WITH loss_score + draw_score + won_score + shape_score AS score
RETURN sum(score) AS part1;

MATCH (a)-[:BEATS]->(b)
MERGE (a)-[:ANSWER {code: 'X', val: 0}]->(b)
MERGE (b)-[:ANSWER {code: 'Z', val: 6}]->(a);
MATCH (a:Gesture)
MERGE (a)-[:ANSWER {code: 'Y', val: 3}]->(a);

UNWIND split($data, '\n') AS line
WITH split(line, " ") AS line
WITH line [0] AS opp_move, line [1] AS strategy
MATCH (opp_g:Gesture WHERE opp_g.opp_key = opp_move)
  -[a:ANSWER WHERE a.code = strategy]->(my_g:Gesture)
RETURN sum (a.val + my_g.val) AS part2;
