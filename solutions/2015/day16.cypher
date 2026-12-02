// Advent of Code 2015 - Day 16: Aunt Sue
// https://adventofcode.com/2015/day/16
// The puzzle has no example input; examples/day16.txt is a small made-up list (Sue 1 matches part 1, Sue 2 part 2).
// Each Sue is a node with her remembered compounds as properties; the MFCSAM tape is a map literal.

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE trim(l) <> ''] AS line
LET head = split(line, ': ')[0]
LET rest = substring(line, size(head) + 2)
CREATE (s:Sue {id: toInteger(split(head, ' ')[1])})
WITH s, [kv IN split(rest, ', ') | split(kv, ': ')] AS kvs
UNWIND kvs AS kv
SET s[kv[0]] = toInteger(kv[1])
RETURN count(*) AS facts;

CYPHER 25
LET tape = {children: 3, cats: 7, samoyeds: 2, pomeranians: 3, akitas: 0,
            vizslas: 0, goldfish: 5, trees: 3, cars: 2, perfumes: 1}
MATCH (s:Sue)
LET ks = [k IN keys(s) WHERE k <> 'id']
LET p1 = all(k IN ks WHERE s[k] = tape[k])
LET p2 = all(k IN ks WHERE CASE
           WHEN k IN ['cats', 'trees'] THEN s[k] > tape[k]
           WHEN k IN ['pomeranians', 'goldfish'] THEN s[k] < tape[k]
           ELSE s[k] = tape[k] END)
RETURN head(collect(CASE WHEN p1 THEN s.id END)) AS part1,
       head(collect(CASE WHEN p2 THEN s.id END)) AS part2;
