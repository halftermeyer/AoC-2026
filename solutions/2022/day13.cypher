// Advent of Code 2022 - Day 13: Distress Signal  (ported from github.com/halftermeyer/AoC-2022-cypher)
// https://adventofcode.com/2022/day/13
// Port: LOAD CSV FIELDTERMINATOR "\n" -> split($data, '\n') ('' -> null);
// apoc.refactor.mergeNodes(packs, {mergeRels: true}) -> re-point LEFT/RIGHT to the first node of each val, delete the rest;
// apoc.periodic.commit(apoc.cypher.runMany(rules)) -> fixed-point loop whose body runs the same rules as
// sequential CALL {} blocks; apoc.cypher.run("RETURN " + packet) (dynamic Cypher used as a list-literal parser),
// apoc.meta.cypher.type and apoc.convert.toJson -> string decoding: type from the first character, the list as
// its top-level element strings (reduce over characters with a depth counter), "[" + string.join + "]" back.
// Part 1 and part 2 each start from an empty graph, as in the original.

// ===================== PART 1 =====================
MATCH (n) DETACH DELETE n;

CREATE INDEX packet_val
IF NOT EXISTS
FOR (p:Packet) ON (p.val);

CYPHER 25
WITH [x IN split($data, '\n') | CASE x WHEN '' THEN null ELSE x END] AS lines
WITH [ix IN range(0, size(lines)-1)|{ix:ix, val:lines[ix], pair:1 + ix/3}] AS lines
UNWIND lines AS packet
WITH packet
WHERE packet.val IS NOT null
CREATE (p:Packet)
SET p = packet;

MATCH (p:Packet)
WITH DISTINCT (p.pair) AS pair
CREATE (p:Pair:Root {pair: pair});

MATCH (pair:Pair)
WITH pair, pair.pair AS pairid
MATCH(pack:Packet WHERE pack.pair = pairid)
WITH pair, pack, pack.ix AS ix
ORDER BY ix
WITH pair, collect(pack) AS packs
WITH pair, packs[0] AS left, packs[1] AS right
CREATE (pair)-[:LEFT]->(left)
CREATE (pair)-[:RIGHT]->(right);

// apoc.refactor.mergeNodes(packs, {properties:"combine", mergeRels:true}) (ix / pair are not used afterwards)
CYPHER 25
MATCH (p:Packet)
WITH p.val AS val, p ORDER BY p.ix
WITH val, collect(p) AS packs
WITH packs[0] AS keep, packs[1..] AS dups
UNWIND dups AS dup
CALL (keep, dup) {
  OPTIONAL MATCH (dup)<-[r:LEFT]-(pair)
  FOREACH (_ IN CASE WHEN r IS NULL THEN [] ELSE [1] END | CREATE (pair)-[:LEFT]->(keep))
  WITH dup
  OPTIONAL MATCH (dup)<-[r:RIGHT]-(pair)
  FOREACH (_ IN CASE WHEN r IS NULL THEN [] ELSE [1] END | CREATE (pair)-[:RIGHT]->(keep))
  WITH DISTINCT dup
  DETACH DELETE dup
}
RETURN count(*) AS merged;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // periodic.commit commits the round that brings limit to 0 (the 1/0 loop would roll it back),
  // so the stop test runs first
  WITH COUNT {(r:Root&!Decided)} AS todo
  WITH CASE WHEN todo = 0 THEN 1/0 ELSE todo END AS todo
  // rule 1_distinct
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE left_type = "INTEGER"
    AND right_type = "INTEGER"
    AND left_obj_val <> right_obj_val
    CREATE (sub:Pair:Decided {right_order: left_obj_val < right_obj_val})
    CREATE (pair)-[:SUB_PAIR {rule:"1_distint"}]->(sub)
  }
  // rule 1_equal
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE left_type = "INTEGER"
    AND right_type = "INTEGER"
    AND left_obj_val = right_obj_val
    CREATE (sub:Pair:Tie)
    CREATE (pair)-[:SUB_PAIR {rule:"1_equal"}]->(sub)
  }
  // rule 2 right_out_of_items
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(left_obj_val) > 0
    AND size(right_obj_val) = 0
    CREATE (sub:Pair:Decided {right_order: false})
    CREATE (pair)-[:SUB_PAIR {rule:"2_right_out_of_items"}]->(sub)
  }
  // rule 2 left_out_of_items
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(right_obj_val) > 0
    AND size(left_obj_val) = 0
    CREATE (sub:Pair:Decided {right_order: true})
    CREATE (pair)-[:SUB_PAIR {rule:"2_left_out_of_items"}]->(sub)
  }
  // rule 2 both_out_of_items
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(right_obj_val) = 0
    AND size(left_obj_val) = 0
    CREATE (sub:Pair:Tie)
    CREATE (pair)-[:SUB_PAIR {rule:"2_both_out_of_items"}]->(sub)
  }
  // rule 2 both provide
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(left_obj_val) > 0
    AND size(right_obj_val) > 0
    WITH *,
        left_obj_val[0] AS left_head,
        right_obj_val[0] AS right_head,
        left_obj_val[1..] AS left_tail,
        right_obj_val[1..] AS right_tail
    WITH *,
        left_head AS left_head_obj_str,
        right_head AS right_head_obj_str,
        "[" + string.join(left_tail, ",") + "]" AS left_tail_obj_str,
        "[" + string.join(right_tail, ",") + "]" AS right_tail_obj_str
    MERGE (new_left_head:Packet {val: left_head_obj_str})
    MERGE (new_right_head:Packet {val: right_head_obj_str})
    MERGE (new_left_tail:Packet {val: left_tail_obj_str})
    MERGE (new_right_tail:Packet {val: right_tail_obj_str})
    CREATE (sub:Pair)
    CREATE (pair)-[:SUB_PAIR {rule:"2_both_provide"}]->(sub)
    CREATE (tieBreaker:Pair:TieBreaker)
    CREATE (sub)-[:SUB_PAIR {rule:"2_both_provide_tie_breaker"}]->(tieBreaker)
    CREATE (sub)-[:RIGHT]->(new_right_head)
    CREATE (sub)-[:LEFT]->(new_left_head)
    CREATE (tieBreaker)-[:RIGHT]->(new_right_tail)
    CREATE (tieBreaker)-[:LEFT]->(new_left_tail)
  }
  // rule 3_left
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE left_type = "INTEGER"
    AND NOT right_type = "INTEGER"
    CREATE (sub:Pair)
    CREATE (pair)-[:SUB_PAIR {rule:"3_left"}]->(sub)
    MERGE (new_left:Packet {val: "["+left_obj_str_val+"]"})
    CREATE (sub)-[:RIGHT]->(right)
    CREATE (sub)-[:LEFT]->(new_left)
    CREATE (left)-[:TRANSFORMED {rule:"3_left"}]->(new_left)
  }
  // rule 3_right
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type = "INTEGER"
    AND NOT left_type = "INTEGER"
    CREATE (sub:Pair)
    CREATE (pair)-[:SUB_PAIR {rule:"3_right"}]->(sub)
    MERGE (new_right:Packet {val: "["+right_obj_str_val+"]"})
    CREATE (sub)-[:RIGHT]->(new_right)
    CREATE (sub)-[:LEFT]->(left)
    CREATE (right)-[:TRANSFORMED {rule:"3_right"}]->(new_right)
  }
  // recurrence
  CALL {
    MATCH (p:Pair&!Decided)-[:SUB_PAIR]->
      (sub:Pair&Decided)
    SET
      p.right_order = sub.right_order,
      p:Decided
  }
  CALL {
    MATCH (p:Pair&!Decided&!Tie)-[:SUB_PAIR]->
      (sub:Pair&Tie)
    WHERE NOT EXISTS {(p)-[:SUB_PAIR]->(:TieBreaker|Decided)}
    SET p:Tie
  }
  CALL {
    MATCH (p:Pair&!Decided&!Tie)-[:SUB_PAIR]->
      (sub:Pair&Tie),
      (p)-[:SUB_PAIR]->(tb:TieBreaker)
    REMOVE tb:TieBreaker
  }
  MATCH (r:Root&!Decided)
  WITH count(r) AS limit
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (s:Root)
WITH s.pair as pair, s
WHERE s.right_order
RETURN sum(pair) AS part1;

// ===================== PART 2 =====================
MATCH (n) DETACH DELETE n;

///// TO LAZY TO SORT, WILL COMPUTE ALL POSSIBLE PAIR
// AND COUNT HOW MANY BEFORE EACH DIVIDER

CYPHER 25
CALL {
  WITH [x IN split($data, '\n') | CASE x WHEN '' THEN null ELSE x END] AS lines
  WITH [line IN lines|{val:line, divider: false}] AS lines
  UNWIND lines AS packet
  WITH packet
  WHERE packet.val IS NOT null
  RETURN packet
  UNION
  UNWIND [
        {val: "[[2]]", divider: true},
        {val: "[[6]]", divider: true}
      ] AS packet
  RETURN packet
}
WITH packet
CREATE (p:Packet:Init)
SET p = packet;

MATCH (left:Packet&Init),(right:Packet&Init)
WHERE (left.divider AND NOT right.divider)
OR (left.divider AND right.divider AND id(left) < id(right))
CREATE (pair:Pair:Root)
CREATE (pair)-[:LEFT]->(left)
CREATE (pair)-[:RIGHT]->(right);

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // periodic.commit commits the round that brings limit to 0 (the 1/0 loop would roll it back),
  // so the stop test runs first
  WITH COUNT {(r:Root&!Decided)} AS todo
  WITH CASE WHEN todo = 0 THEN 1/0 ELSE todo END AS todo
  // rule 1_distinct
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE left_type = "INTEGER"
    AND right_type = "INTEGER"
    AND left_obj_val <> right_obj_val
    CREATE (sub:Pair:Decided {right_order: left_obj_val < right_obj_val})
    CREATE (pair)-[:SUB_PAIR {rule:"1_distint"}]->(sub)
  }
  // rule 1_equal
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE left_type = "INTEGER"
    AND right_type = "INTEGER"
    AND left_obj_val = right_obj_val
    CREATE (sub:Pair:Tie)
    CREATE (pair)-[:SUB_PAIR {rule:"1_equal"}]->(sub)
  }
  // rule 2 right_out_of_items
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(left_obj_val) > 0
    AND size(right_obj_val) = 0
    CREATE (sub:Pair:Decided {right_order: false})
    CREATE (pair)-[:SUB_PAIR {rule:"2_right_out_of_items"}]->(sub)
  }
  // rule 2 left_out_of_items
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(right_obj_val) > 0
    AND size(left_obj_val) = 0
    CREATE (sub:Pair:Decided {right_order: true})
    CREATE (pair)-[:SUB_PAIR {rule:"2_left_out_of_items"}]->(sub)
  }
  // rule 2 both_out_of_items
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(right_obj_val) = 0
    AND size(left_obj_val) = 0
    CREATE (sub:Pair:Tie)
    CREATE (pair)-[:SUB_PAIR {rule:"2_both_out_of_items"}]->(sub)
  }
  // rule 2 both provide
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type STARTS WITH "LIST"
    AND  left_type STARTS WITH "LIST"
    AND size(left_obj_val) > 0
    AND size(right_obj_val) > 0
    WITH *,
        left_obj_val[0] AS left_head,
        right_obj_val[0] AS right_head,
        left_obj_val[1..] AS left_tail,
        right_obj_val[1..] AS right_tail
    WITH *,
        left_head AS left_head_obj_str,
        right_head AS right_head_obj_str,
        "[" + string.join(left_tail, ",") + "]" AS left_tail_obj_str,
        "[" + string.join(right_tail, ",") + "]" AS right_tail_obj_str
    MERGE (new_left_head:Packet {val: left_head_obj_str})
    MERGE (new_right_head:Packet {val: right_head_obj_str})
    MERGE (new_left_tail:Packet {val: left_tail_obj_str})
    MERGE (new_right_tail:Packet {val: right_tail_obj_str})
    CREATE (sub:Pair)
    CREATE (pair)-[:SUB_PAIR {rule:"2_both_provide"}]->(sub)
    CREATE (tieBreaker:Pair:TieBreaker)
    CREATE (sub)-[:SUB_PAIR {rule:"2_both_provide_tie_breaker"}]->(tieBreaker)
    CREATE (sub)-[:RIGHT]->(new_right_head)
    CREATE (sub)-[:LEFT]->(new_left_head)
    CREATE (tieBreaker)-[:RIGHT]->(new_right_tail)
    CREATE (tieBreaker)-[:LEFT]->(new_left_tail)
  }
  // rule 3_left
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE left_type = "INTEGER"
    AND NOT right_type = "INTEGER"
    CREATE (sub:Pair)
    CREATE (pair)-[:SUB_PAIR {rule:"3_left"}]->(sub)
    MERGE (new_left:Packet {val: "["+left_obj_str_val+"]"})
    CREATE (sub)-[:RIGHT]->(right)
    CREATE (sub)-[:LEFT]->(new_left)
    CREATE (left)-[:TRANSFORMED {rule:"3_left"}]->(new_left)
  }
  // rule 3_right
  CALL {
    MATCH (left:Packet)<-[:LEFT]-(pair:Pair&!TieBreaker&!Decided)-[:RIGHT]->(right:Packet)
    WHERE NOT EXISTS {(pair)-[:SUB_PAIR]->(:!TieBreaker)}
    // apoc.cypher.run("RETURN " + val) + apoc.meta.cypher.type + apoc.convert.toJson -> string decoding
    WITH pair, left, right,
        CASE WHEN left.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS left_type,
        CASE WHEN right.val STARTS WITH "[" THEN "LIST" ELSE "INTEGER" END AS right_type
    WITH *,
        CASE left_type WHEN "INTEGER" THEN toInteger(left.val)
          WHEN "LIST" THEN CASE left.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(left.val, 1, size(left.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS left_obj_val,
        CASE right_type WHEN "INTEGER" THEN toInteger(right.val)
          WHEN "LIST" THEN CASE right.val WHEN "[]" THEN [] ELSE
            reduce(acc = {d: 0, items: [""]}, c IN split(substring(right.val, 1, size(right.val) - 2), "") |
              CASE WHEN c = "," AND acc.d = 0 THEN {d: 0, items: acc.items + [""]}
              ELSE {d: acc.d + CASE c WHEN "[" THEN 1 WHEN "]" THEN -1 ELSE 0 END,
                    items: acc.items[..-1] + [acc.items[-1] + c]} END).items END
        END AS right_obj_val,
        left.val AS left_obj_str_val,
        right.val AS right_obj_str_val
    WHERE right_type = "INTEGER"
    AND NOT left_type = "INTEGER"
    CREATE (sub:Pair)
    CREATE (pair)-[:SUB_PAIR {rule:"3_right"}]->(sub)
    MERGE (new_right:Packet {val: "["+right_obj_str_val+"]"})
    CREATE (sub)-[:RIGHT]->(new_right)
    CREATE (sub)-[:LEFT]->(left)
    CREATE (right)-[:TRANSFORMED {rule:"3_right"}]->(new_right)
  }
  // recurrence
  CALL {
    MATCH (p:Pair&!Decided)-[:SUB_PAIR]->
      (sub:Pair&Decided)
    SET
      p.right_order = sub.right_order,
      p:Decided
  }
  CALL {
    MATCH (p:Pair&!Decided&!Tie)-[:SUB_PAIR]->
      (sub:Pair&Tie)
    WHERE NOT EXISTS {(p)-[:SUB_PAIR]->(:TieBreaker|Decided)}
    SET p:Tie
  }
  CALL {
    MATCH (p:Pair&!Decided&!Tie)-[:SUB_PAIR]->
      (sub:Pair&Tie),
      (p)-[:SUB_PAIR]->(tb:TieBreaker)
    REMOVE tb:TieBreaker
  }
  MATCH (r:Root&!Decided)
  WITH count(r) AS limit
  RETURN limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS rounds;

MATCH (left:Init)<-[:LEFT]-(r:Root)-[:RIGHT]->(right:Init)
WHERE r.right_order
CREATE (left)-[:BEFORE]->(right);

MATCH (left:Init)<-[:LEFT]-(r:Root)-[:RIGHT]->(right:Init)
WHERE NOT r.right_order
CREATE (left)<-[:BEFORE]-(right);

///// TOO LAZY TO SORT

MATCH (div:Init WHERE div.divider)
MATCH (d:Init)
WHERE EXISTS {(d)-[:BEFORE]->(div)}
WITH DISTINCT div, d
WITH div, count(d) + 1 AS div_ix
WITH collect(div_ix) AS div_ixs
RETURN reduce(prod=1, ix IN div_ixs | prod * ix) AS part2;
