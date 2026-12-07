// Advent of Code 2026 - Day 7: Lava Flows (graph variant)
// https://adventofcode.com/2026/day/7
// $data = puzzle input. Statements end with ';' at end of line.
// Locations are (:Loc {name}) nodes, and each instruction a (:Def) node that DEFINES its location FROM the locations it
// needs. A fixed-point loop gives coordinates to every location with a definition whose inputs are all known, until
// SHOVEL is known (or a round finds nothing new).

CYPHER 25
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
WITH split(line, ' ') AS w
UNWIND [w[0]] + CASE WHEN w[3] = 'from' THEN [w[4]] WHEN w[2] = 'between' THEN [w[3], w[5]] ELSE [] END AS name
WITH DISTINCT name
CREATE (:Loc {name: name});

CYPHER 25
CREATE INDEX loc_name IF NOT EXISTS FOR (l:Loc) ON (l.name);

CYPHER 25
CREATE INDEX def_seq IF NOT EXISTS FOR (d:Def) ON (d.seq);

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE l <> '']
UNWIND range(0, size(lines) - 1) AS seq
WITH seq, split(lines[seq], ' ') AS w
MATCH (target:Loc {name: w[0]})
CREATE (d:Def {seq: seq, kind: CASE WHEN w[2] = 'at' THEN 'at' WHEN w[3] = 'from' THEN 'from' ELSE 'between' END,
               xy: CASE WHEN w[2] = 'at' THEN [c IN split(w[3], ',') | toInteger(c)]
                        WHEN w[3] = 'from' THEN [c IN split(w[2], ',') | toInteger(c)] END})-[:DEFINES]->(target)
WITH d, CASE WHEN w[3] = 'from' THEN [w[4]] WHEN w[2] = 'between' THEN [w[3], w[5]] ELSE [] END AS deps
UNWIND deps AS dep
MATCH (u:Loc {name: dep})
CREATE (d)-[:FROM]->(u);

CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  MATCH (d:Def)-[:DEFINES]->(l:Loc)
  WHERE l.xy IS NULL AND NOT EXISTS { (d)-[:FROM]->(u:Loc) WHERE u.xy IS NULL }
  WITH l, d, COLLECT { MATCH (d)-[:FROM]->(u:Loc) RETURN u.xy } AS inputs
  WITH l, CASE d.kind
      WHEN 'at' THEN d.xy
      WHEN 'from' THEN [inputs[0][0] + d.xy[0], inputs[0][1] + d.xy[1]]
      ELSE [(inputs[0][0] + inputs[1][0]) / 2, (inputs[0][1] + inputs[1][1]) / 2]
    END AS xy
  WITH collect([l, xy]) AS found
  // stop when SHOVEL was already known before this round, or when the round finds nothing new
  WITH found, CASE WHEN size(found) = 0 OR COUNT { (s:Loc {name: 'SHOVEL'}) WHERE s.xy IS NOT NULL } > 0
                   THEN 1 / 0 ELSE 0 END AS go
  FOREACH (f IN found | SET (f[0]).xy = f[1])
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 1
CYPHER 25
MATCH (s:Loc {name: 'SHOVEL'})
RETURN toString(s.xy[0]) + ',' + toString(s.xy[1]) AS part1;

// part 2: X is not found by propagation: around it, most locations are only tied to other unknown locations (an offset
// between two of them, or one halfway between two others). Every definition is a linear equation on the locations,
// a row: (:Def)-[:T {c}]->(:Loc) terms, and x, y on the right ("from": target - other = offset; "between": 2 target -
// a - b = 0). Gauss-Jordan elimination on the graph, one row per round in the input order: the row loses the
// locations that already have a pivot row (it absorbs their rows), takes one of its remaining locations as its
// pivot, (:Def)-[:PIVOT]->(:Loc), and that location is removed from the other pivot rows. X is known once its pivot
// row has no other location. The coefficients are halves at worst (powers of two), so floats stay exact.
CYPHER 25
MATCH (d:Def)-[r:DEFINES|FROM]->(l:Loc)
WITH d, l, sum(CASE WHEN type(r) = 'FROM' THEN -1.0 WHEN d.kind = 'between' THEN 2.0 ELSE 1.0 END) AS c
WHERE c <> 0.0
CREATE (d)-[:T {c: c}]->(l);

CYPHER 25
MATCH (d:Def)
SET d.x = toFloat(coalesce(d.xy[0], 0)), d.y = toFloat(coalesce(d.xy[1], 0));

CYPHER 25
UNWIND range(0, 1_000_000) AS seq
CALL (seq) {
  // stop after the last row, or once X is known
  WITH seq, CASE WHEN seq >= COUNT { (:Def) }
                   OR COUNT { (q:Def)-[:PIVOT]->(:Loc {name: 'X'}) WHERE COUNT { (q)-[:T]->() } = 1 } > 0
                 THEN 1 / 0 ELSE 0 END AS go
  MATCH (e:Def {seq: seq})
  // 1. absorb the pivot rows of the locations the row has (e - f * p: p holds the location once, with 1)
  CALL (e) {
    MATCH (e)-[t:T]->(l:Loc)<-[:PIVOT]-(p:Def)
    WITH e, t, l, p, t.c AS f
    SET e.x = e.x - f * p.x, e.y = e.y - f * p.y
    DELETE t
    WITH e, l, p, f
    MATCH (p)-[s:T]->(w:Loc) WHERE w <> l
    MERGE (e)-[u:T]->(w) ON CREATE SET u.c = 0.0
    SET u.c = u.c - f * s.c
  }
  CALL (e) {
    MATCH (e)-[u:T]->() WHERE u.c = 0.0
    DELETE u
  }
  // 2. a location left in the row becomes its pivot (scaled to 1) and leaves the other pivot rows
  CALL (e) {
    MATCH (e)-[t:T]->(v:Loc)
    WITH e, t.c AS f, v ORDER BY v.name LIMIT 1
    SET e.x = e.x / f, e.y = e.y / f
    WITH e, f, v
    CALL (e, f) {
      MATCH (e)-[u:T]->()
      SET u.c = u.c / f
    }
    CREATE (e)-[:PIVOT]->(v)
    WITH e, v
    MATCH (q:Def)-[r:T]->(v) WHERE q <> e AND EXISTS { (q)-[:PIVOT]->() }
    WITH e, v, q, r, r.c AS g
    SET q.x = q.x - g * e.x, q.y = q.y - g * e.y
    DELETE r
    WITH e, v, q, g
    CALL (e, v, q, g) {
      MATCH (e)-[s:T]->(w:Loc) WHERE w <> v
      MERGE (q)-[u:T]->(w) ON CREATE SET u.c = 0.0
      SET u.c = u.c - g * s.c
    }
    CALL (q) {
      MATCH (q)-[u:T]->() WHERE u.c = 0.0
      DELETE u
    }
  }
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

CYPHER 25
OPTIONAL MATCH (q:Def)-[:PIVOT]->(:Loc {name: 'X'}) WHERE COUNT { (q)-[:T]->() } = 1
RETURN CASE WHEN q IS NULL THEN null ELSE toString(toInteger(q.x)) + ',' + toString(toInteger(q.y)) END AS part2;
