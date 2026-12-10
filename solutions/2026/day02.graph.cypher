// Advent of Code 2026 - Day 2: Fulminating Farmland (graph variant)
// https://adventofcode.com/2026/day/2
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: obbvb (part 1 = 16). Example 2: rybryb (part 2 example, rearranged total = 32).
// The dial is a ring of six (:Colour) nodes joined by [:NEXT]. The cost of every move is read off the ring once: the
// shortest walk forward from a colour to another (at least one step, so a colour back to itself is the full turn)
// becomes a [:STEP {d}] relationship, 36 in all. The sequence is a chain of (:Press) nodes, each [:IS] a colour.

CYPHER 25
LET cycle = split('roygbv', '')
UNWIND range(0, 5) AS i
CREATE (:Colour {name: cycle[i], i: i});

CYPHER 25
MATCH (a:Colour), (b:Colour {i: (a.i + 1) % 6})
CREATE (a)-[:NEXT]->(b);

CYPHER 25
MATCH p = ANY SHORTEST (a:Colour)-[:NEXT]->{1,6}(b:Colour)
CREATE (a)-[:STEP {d: length(p)}]->(b);

// the dial starts on red: press 0 (:Start); presses 1.. are the characters
CYPHER 25
LET chars = split(trim($data), '')
UNWIND range(0, size(chars)) AS i
MATCH (c:Colour {name: CASE i WHEN 0 THEN 'r' ELSE chars[i - 1] END})
CREATE (:Press {i: i})-[:IS]->(c);

CYPHER 25
CREATE INDEX press_i IF NOT EXISTS FOR (p:Press) ON (p.i);

CYPHER 25
MATCH (s:Press {i: 0}) SET s:Start
WITH 1 AS one
MATCH (a:Press), (b:Press {i: a.i + 1})
CREATE (a)-[:THEN]->(b);

// part 1: every [:THEN] between two presses costs the [:STEP] between their colours
CYPHER 25
MATCH (p:Press)-[:THEN]->(q:Press), (p)-[:IS]->(:Colour)-[s:STEP]->(:Colour)<-[:IS]-(q)
RETURN sum(s.d) AS part1;

// part 2: greedy, always the furthest move still available. On a colour, its remaining presses are all taken at once
// (a full turn each, the furthest move there is); then the dial moves on along the longest [:STEP] to a colour with
// presses left. A (:Dial) node [:AT] the current colour keeps the total; each colour holds its presses left.
CYPHER 25
MATCH (c:Colour)
SET c.left = COUNT { (c)<-[:IS]-(p:Press) WHERE NOT p:Start };

CYPHER 25
MATCH (r:Colour {name: 'r'})
CREATE (:Dial {total: 0})-[:AT]->(r);

// one colour per round (at most 6 rounds + 1); the loop stops (1 / 0, rolled back) once no press is left
CYPHER 25
UNWIND range(1, 100) AS round
CALL (round) {
  WITH round, CASE WHEN COUNT { MATCH (c:Colour) WHERE c.left > 0 } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (d:Dial)-[at:AT]->(a:Colour)
  SET d.total = d.total + 6 * a.left, a.left = 0
  WITH d, at, a
  OPTIONAL MATCH (a)-[s:STEP]->(b:Colour) WHERE b.left > 0
  WITH d, at, s, b ORDER BY s.d DESC LIMIT 1
  SET d.total = d.total + coalesce(s.d, 0)
  FOREACH (x IN CASE WHEN b IS NULL THEN [] ELSE [b] END |
    SET x.left = x.left - 1
    DELETE at
    CREATE (d)-[:AT]->(x))
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
MATCH (d:Dial)
RETURN d.total AS part2;
