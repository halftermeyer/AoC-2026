// Advent of Code 2021 - Day 10: Syntax Scoring  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/10

// ingestion (LOAD CSV + linenumber() -> split($data) + index)
MATCH (n) DETACH DELETE n;

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS ix
WITH ix + 1 AS line_no, split(lines[ix], '') AS line
CREATE (:Line {id: line_no, line: line});

// part 1
// (apoc.map.fromPairs -> map comprehension; apoc.coll.insert / apoc.coll.remove -> coll.insert / coll.remove)
CYPHER 25
MATCH (l:Line)
WITH l, {p IN [[')','('], ['}','{'], [']','['], ['>', '<']] | p[0]: p[1]}
  AS par_map
SET l.stack = reduce(stack = [], chunk IN l.line |
  CASE stack [0]
    WHEN 'ILLEGAL' THEN stack // work is over
    ELSE
      CASE chunk IN ['(', '{', '[', '<']
        WHEN true // stack opening
          THEN coll.insert(stack, 0, chunk)
        ELSE // unstack on stack top / closing match
          CASE par_map[chunk] = stack[0] // match ?
            WHEN true THEN coll.remove(stack, 0)
            ELSE ['ILLEGAL', chunk] // mismatch
        END
      END
    END);

CYPHER 25
WITH {p IN [[')',3], ['}',1197], [']',57], ['>', 25137]] | p[0]: p[1]}
  AS points_map
MATCH (l) WHERE l.stack[0] = 'ILLEGAL'
RETURN sum(points_map[l.stack[1]]) AS part1;

// part 2
CYPHER 25
WITH {p IN [['(',1], ['[',2], ['{',3], ['<', 4]] | p[0]: p[1]} AS points_map
MATCH (l) WHERE l.stack[0] <> 'ILLEGAL'
WITH reduce(total= 0, chunk in l.stack |
    total * 5 + points_map[chunk]
) AS score ORDER BY score
WITH collect(score) AS scores
RETURN scores[size(scores)/2] AS part2;
