// Advent of Code 2023 - Day 21: Step Counter  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/21
// Example: 6 steps instead of 64 ($steps). The notebook solves part 1 only.
// @example-params {steps: 6}
// @params {steps: 64}
// Port: the notebook builds the grid in networkx (nodes id = 1000 * i + j with labels Source / Free / Rock,
// EAST / WEST / SOUTH / NORTH edges both ways), loads it into GDS (gds.graph.networkx.load), filters out the
// rocks (gds.graph.filter) and exports the result to a new database (gds.graph.export). Here the filtered graph
// is created directly in Cypher: the same nodes (rocks left out, plus a :Slot label for the id index) and
// relationships. apoc.coll.union ->
// coll.distinct(list + [i + 1]). The step loop and the answer query are unchanged.

CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS j
UNWIND range(0, size(lines[j]) - 1) AS i
WITH i, j, substring(lines[j], i, 1) AS sym
WHERE sym <> '#'
CREATE (n:Slot {id: 1000 * i + j, i: i, j: j})
SET n:$({S: 'Source', `.`: 'Free'}[sym]);

CREATE INDEX slot_id IF NOT EXISTS FOR (n:Slot) ON (n.id);

MATCH (a:Slot), (b:Slot {id: a.id + 1000})
CREATE (a)-[:EAST]->(b), (b)-[:WEST]->(a);

MATCH (a:Slot), (b:Slot {id: a.id + 1})
CREATE (a)-[:SOUTH]->(b), (b)-[:NORTH]->(a);

MATCH (n) SET n.available_at_step = [], n:Point;

MATCH (n:Source) SET n.available_at_step = [0];

CREATE INDEX point_available_at_step IF NOT EXISTS FOR (n:Point) ON (n.available_at_step);

UNWIND range(0,$steps-1) AS i
CALL {
    WITH i
    MATCH (p:Point WHERE i IN p.available_at_step)-->(neigh)
    SET neigh.available_at_step = coll.distinct(neigh.available_at_step + [i+1])
} IN TRANSACTIONS OF 1 ROWS;

MATCH (n:Point)
WHERE $steps in n.available_at_step
RETURN count(n) AS part1;
