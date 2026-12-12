// Advent of Code 2026 - Day 8: Word Pass (variant: derivation paths, Relate previews)
// https://adventofcode.com/2026/day/8
// $data = puzzle input. Statements end with ';' at end of line.
// @preview path-construction,path-concatenation
// @relate 1.5.0
// Relate 1.6.0 hides both previews, so this variant runs on 1.5.0 only (the app offers to switch).
// The graph of day08.graph.cypher, but each password letter's answer is a path built hop by hop: start from
// PATH[p] (a path of one node, path-construction), then append each COPY_OF hop with p || PATH[x, r, y]
// (path-concatenation) until the last node is a seed letter. The path is the letter's whole derivation: its last node
// holds the letter, its length is the number of copies. (The accumulator is not called `path`: with a variable of
// that name in scope, Relate 1.5.0 reads PATH[...] as a variable, FEEDBACK 5.6.)
// Only the letters that matter become nodes: the seed's letters, the password's positions, and, by a fixed-point
// loop, the position each of them was copied from: (:Pos)-[:COPY_OF]->(:Pos). A password letter is the seed letter at
// the end of its COPY_OF chain (the copy rule is explained in day08.cypher).

CYPHER 25
LET seed = split(split(split($data, '\n')[0], ': ')[1], '')
UNWIND range(0, size(seed) - 1) AS i
CREATE (:Pos {i: i, letter: seed[i]});

CYPHER 25
CREATE INDEX pos_i IF NOT EXISTS FOR (p:Pos) ON (p.i);

CYPHER 25
LET lines = split($data, '\n')
LET start = toInteger(split(lines[1], ': ')[1])
UNWIND range(start - 1, start + toInteger(split(lines[2], ': ')[1]) - 2) AS i
MERGE (p:Pos {i: i})
SET p:Password;

// each round links every position past the seed that has no source yet to the position it copies
CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  LET s = size(split(split(split($data, '\n')[0], ': ')[1], ''))
  OPTIONAL MATCH (p:Pos) WHERE p.i >= s AND NOT EXISTS { (p)-[:COPY_OF]->() }
  WITH s, collect(p) AS open
  WITH s, open, CASE size(open) WHEN 0 THEN 1 / 0 ELSE 0 END AS go
  UNWIND open AS p
  WITH p, p.i - s AS m, toInteger(floor((sqrt(8.0 * (p.i - s) + 1) - 1) / 2)) AS n0
  WITH p, m, CASE WHEN n0 * (n0 + 1) / 2 > m THEN n0 WHEN (n0 + 1) * (n0 + 2) / 2 <= m THEN n0 + 2 ELSE n0 + 1 END AS n
  MERGE (q:Pos {i: 2 * n - 2 - (m - (n - 1) * n / 2)})
  MERGE (p)-[:COPY_OF]->(q)
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 1
CYPHER 25
MATCH (p:Password)
WITH p, reduce(walk = PATH[p], hop IN range(1, 64) |
  reduce(z = walk, x IN [last(nodes(walk))] | coalesce(head([(x)-[r:COPY_OF]->(y) | walk || PATH[x, r, y]]), walk))) AS derivation
ORDER BY p.i
RETURN reduce(word = '', d IN collect(last(nodes(derivation)).letter) | word + d) AS part1,
       max(length(derivation)) AS mostCopies;

// part 2: the same, 10^14 letters further: a new set of password positions, the same loop (it only follows the new
// ones), and about eight COPY_OF hops per letter down to the seed.
CYPHER 25
LET lines = split($data, '\n')
LET start = toInteger(split(lines[1], ': ')[1]) + 100_000_000_000_000
UNWIND range(start - 1, start + toInteger(split(lines[2], ': ')[1]) - 2) AS i
MERGE (p:Pos {i: i})
SET p:Password2;

CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  LET s = size(split(split(split($data, '\n')[0], ': ')[1], ''))
  OPTIONAL MATCH (p:Pos) WHERE p.i >= s AND NOT EXISTS { (p)-[:COPY_OF]->() }
  WITH s, collect(p) AS open
  WITH s, open, CASE size(open) WHEN 0 THEN 1 / 0 ELSE 0 END AS go
  UNWIND open AS p
  WITH p, p.i - s AS m, toInteger(floor((sqrt(8.0 * (p.i - s) + 1) - 1) / 2)) AS n0
  WITH p, m, CASE WHEN n0 * (n0 + 1) / 2 > m THEN n0 WHEN (n0 + 1) * (n0 + 2) / 2 <= m THEN n0 + 2 ELSE n0 + 1 END AS n
  MERGE (q:Pos {i: 2 * n - 2 - (m - (n - 1) * n / 2)})
  MERGE (p)-[:COPY_OF]->(q)
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
MATCH (p:Password2)
WITH p, reduce(walk = PATH[p], hop IN range(1, 64) |
  reduce(z = walk, x IN [last(nodes(walk))] | coalesce(head([(x)-[r:COPY_OF]->(y) | walk || PATH[x, r, y]]), walk))) AS derivation
ORDER BY p.i
RETURN reduce(word = '', d IN collect(last(nodes(derivation)).letter) | word + d) AS part2,
       max(length(derivation)) AS mostCopies;
