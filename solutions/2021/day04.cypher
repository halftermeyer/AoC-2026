// Advent of Code 2021 - Day 4: Giant Squid  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/4

// part 1

MATCH (n) DETACH DELETE n;
// (Neo4j 4 'CREATE BTREE INDEX' -> plain range index; the original indexes n.item, which no node has)
CREATE INDEX item_comp IF NOT EXISTS FOR (n:Item) ON (n.board, n.line, n.item, n.value, n.available);

// ingestion: the original used ingestion.py to print one CREATE per item; here the same in Cypher.
// Line 0 = draws, then blocks of (blank line + 5 board lines). available = index of the value in the draws.
CYPHER 25
LET lines = split($data, '\n')
LET draws = [x IN split(lines[0], ',') | toInteger(x)]
UNWIND range(2, size(lines) - 1) AS j
WITH draws, lines[j] AS line, (j - 2) / 6 AS board_i, (j - 2) % 6 AS line_j
WHERE trim(line) <> ''
LET items = [x IN split(trim(line), ' ') WHERE x <> '' | toInteger(x)]
UNWIND range(0, size(items) - 1) AS item_k
CREATE (:Item {board: board_i, line: line_j, col: item_k, value: items[item_k],
               available: coll.indexOf(draws, items[item_k])});

MATCH (left:Item), (right:Item)
WHERE left.board = right.board
AND left.line = right.line
AND left.col < right.col
AND left.col + 1 = right.col
MERGE (left)-[:NEXT_TO]->(right);

MATCH (up:Item), (down:Item)
WHERE up.board = down.board
AND up.col = down.col
AND up.line < down.line
AND up.line + 1 = down.line
MERGE (up)-[:ABOVE]->(down);

// (apoc.coll.sum -> reduce)
CALL {MATCH p=(first)-[:NEXT_TO*4]->(last) RETURN p
UNION
MATCH p=(first)-[:ABOVE*4]->(last) RETURN p}
WITH p, [n IN nodes(p)|n.available] AS avs_from
UNWIND avs_from AS av_from
WITH p, max(av_from) AS av_from
WITH p, av_from ORDER BY av_from ASC LIMIT 1
WITH p, av_from, nodes(p)[0].board AS board
MATCH (i:Item)
WHERE i.board = board AND i.available > av_from
WITH p, av_from, board, collect(i.value) AS unmarkeds
MATCH (i:Item)
WHERE i.board = board AND i.available = av_from
WITH p, av_from, board, unmarkeds , i.value AS lastMarked
RETURN toInteger(reduce(s = 0, x IN unmarkeds | s + x) * lastMarked) AS part1;

// part 2 (apoc.coll.min / apoc.coll.max -> coll.min / coll.max)
CALL {MATCH p=(first)-[:NEXT_TO*4]->(last) RETURN p
UNION
MATCH p=(first)-[:ABOVE*4]->(last) RETURN p}
WITH collect(p) AS paths, nodes(p)[0].board AS board
WITH coll.min([p IN paths | coll.max([x IN nodes(p) | x.available])]) AS firstBoardWin, board
WITH firstBoardWin, board ORDER BY firstBoardWin DESC LIMIT 1
MATCH (i:Item)
WHERE i.board = board AND i.available > firstBoardWin
WITH firstBoardWin, board, collect(i.value) AS unmarkeds
MATCH (i:Item)
WHERE i.board = board AND i.available = firstBoardWin
WITH firstBoardWin, board, unmarkeds , i.value AS lastMarked
RETURN toInteger(reduce(s = 0, x IN unmarkeds | s + x) * lastMarked) AS part2;
