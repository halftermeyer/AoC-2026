// Advent of Code 2023 - Day 3: Gear Ratios  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/3
// Port: the Python cell building the {row, col, symbol} list (skipping '.' and newlines) -> list comprehension
// over split($data, '\n'); apoc.text.join -> string.join; apoc.coll.toSet -> coll.distinct. Queries unchanged.

CYPHER 25
LET lines = split($data, '\n')
UNWIND [row IN range(0, size(lines) - 1) | [col IN range(0, size(lines[row]) - 1)
         WHERE substring(lines[row], col, 1) <> '.' | {row: row, col: col, symbol: substring(lines[row], col, 1)}]] AS row_data
UNWIND row_data AS c_data
CALL {
    WITH c_data
    CREATE (:Cell {row:c_data.row, col:c_data.col, symbol:c_data.symbol})
} IN TRANSACTIONS OF 5000 ROWS;

CREATE INDEX cell_row_col IF NOT EXISTS FOR (c:Cell) ON (c.row, c.col);

MATCH (c:Cell)
WHERE NOT "0123456789" CONTAINS c.symbol
SET c:Symbol;

MATCH (c:Cell&!Symbol)
CALL{
    WITH c
    MATCH (x:Cell&!Symbol {row:c.row, col: c.col +1})
    MERGE (c)-[:NEXT]->(x)
    } IN TRANSACTIONS OF 5000 ROWS;

MATCH (s:Cell:Symbol)
CALL{
    WITH s
    MATCH (x:Cell&!Symbol)
    WHERE abs(x.row-s.row) <=1 AND abs(x.col-s.col) <=1
    MERGE (s)-[:NEAR]->(x)
    } IN TRANSACTIONS OF 5000 ROWS;

MATCH (first:Cell&!Symbol WHERE NOT EXISTS {(:Cell&!Symbol)-[:NEXT]->(first)})
    (()-[:NEXT]->(followings:Cell&!Symbol))*
    (last:Cell&!Symbol WHERE NOT EXISTS {(last)-[:NEXT]->(:Cell&!Symbol)})
WHERE any(cell IN [first]+followings WHERE (cell)--(:Symbol))
WITH [first]+followings AS nodes, toInteger(string.join([cell IN [first]+followings | cell.symbol],"")) AS part_number
UNWIND nodes AS n
SET n.partNumber = part_number;

MATCH (first:Cell&!Symbol WHERE NOT EXISTS {(:Cell&!Symbol)-[:NEXT]->(first)} AND first.partNumber IS NOT NULL)
RETURN sum(first.partNumber) AS part1;

MATCH (s:Symbol {symbol:'*'})--(p:Cell&!Symbol)
WITH s, coll.distinct(collect(p.partNumber)) AS partNumbers
WHERE size(partNumbers) = 2
RETURN sum(partNumbers[0]*partNumbers[1]) AS part2;
