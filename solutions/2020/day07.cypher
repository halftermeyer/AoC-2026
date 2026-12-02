// Advent of Code 2020 - Day 7: Handy Haversacks
// https://adventofcode.com/2020/day/7
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: 4 / 32. Example 2 (part 2 only): 126.
// Graph: (:Bag {color})-[:CONTAINS {n}]->(:Bag).

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE trim(l) <> ''] AS line
CREATE (:Bag {color: split(line, ' bags contain ')[0]});

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE trim(l) <> '' AND NOT l CONTAINS 'no other bags'] AS line
LET outer = split(line, ' bags contain ')[0]
UNWIND split(split(line, ' bags contain ')[1], ', ') AS item
LET words = split(trim(item), ' ')
MATCH (o:Bag {color: outer}), (i:Bag {color: words[1] + ' ' + words[2]})
CREATE (o)-[:CONTAINS {n: toInteger(words[0])}]->(i);

// part 1: bags that can (eventually) contain a shiny gold bag
CYPHER 25
MATCH (b:Bag)-[:CONTAINS]->{1,100}(:Bag {color: 'shiny gold'})
RETURN count(DISTINCT b) AS part1;

// part 2: bags inside a shiny gold bag = sum over paths of the product of the counts
CYPHER 25
MATCH (:Bag {color: 'shiny gold'}) (()-[r:CONTAINS]->()){1,100} ()
RETURN sum(reduce(p = 1, x IN r | p * x.n)) AS part2;
