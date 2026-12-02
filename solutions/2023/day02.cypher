// Advent of Code 2023 - Day 2: Cube Conundrum  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/2
// Port: the notebook parses in Python and sends one MERGE statement per (game, draw, color) through
// gds.run_cypher; here the parse is Cypher (split) and the same MERGE runs once per UNWIND row.
// The bag (12 red, 13 green, 14 blue) is the notebook's Python dict, inlined. Part queries unchanged.

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
LET game = toInteger(split(split(line, ': ')[0], ' ')[1])
LET sets = split(split(line, ': ')[1], '; ')
UNWIND range(0, size(sets) - 1) AS draw
UNWIND split(sets[draw], ', ') AS cubes
LET num = toInteger(split(cubes, ' ')[0]), color = split(cubes, ' ')[1]
MERGE (g:Game {id: game})
MERGE (d:Draw {game: game, draw: draw})
MERGE (c:Color {color: color})
MERGE (g)-[:HAS_DRAW]->(d)
MERGE (d)-[:HAS_CUBES_OF_COLOR {num: num}]->(c);

UNWIND [{color: 'red', num: 12}, {color: 'green', num: 13}, {color: 'blue', num: 14}] AS bag
MERGE (b:Bag)
WITH b, bag
MATCH (c:Color {color: bag.color})
MERGE (b)-[:HAS_CUBES {num: bag.num}]->(c);

MATCH (g:Game)
WHERE NOT EXISTS {
    (g)-->(d:Draw)-[hcc]->(:Color)<-[hc WHERE hc.num<hcc.num]-(:Bag)
}
RETURN sum(g.id) AS part1;

MATCH (g:Game)-->(d:Draw)-[r:HAS_CUBES_OF_COLOR]->(c)
WITH g, c, max(r.num) AS max_by_color
WITH g, collect(max_by_color) AS maxs_by_color
WITH g, reduce(acc = 1, mbc IN  maxs_by_color| acc * mbc) AS prod_maxs
RETURN sum(prod_maxs) AS part2;
