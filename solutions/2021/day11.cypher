// Advent of Code 2021 - Day 11: Dumbo Octopus  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/11
// The original solved part 1 only (day11.cypher + flashWave.cypher, apoc.cypher.runMany/runFile +
// apoc.periodic.commit). Part 2 reuses the same step body until every octopus flashed in the same step.

MATCH (n) DETACH DELETE n;

// (LOAD CSV + linenumber() -> split($data) + index)
CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS ix
WITH [x IN split(lines[ix],'') | toInteger(x)] AS line, ix + 1 AS line_no
WITH line_no, line
FOREACH (col_no IN range(0, size(line)-1) |
    CREATE (:Octopus:NotFlashed {x: col_no, y: line_no, flashes: 0, energy: line[col_no]})
)
RETURN count(line) AS _;

// create horizontal rels
MATCH (l:Octopus), (r:Octopus)
WHERE l.y = r.y AND l.x + 1 = r.x
CREATE (l)-[:NEXT_TO {dir: "horizontal", gives_energy: 0}]->(r)
CREATE (r)-[:NEXT_TO {dir: "horizontal", gives_energy: 0}]->(l);
// create vertical rels
MATCH (u:Octopus), (d:Octopus)
WHERE u.y + 1 = d.y AND u.x = d.x
CREATE (u)-[:NEXT_TO {dir: "vertical", gives_energy: 0}]->(d)
CREATE (d)-[:NEXT_TO {dir: "vertical", gives_energy: 0}]->(u);
// create diagonal rels
MATCH (nw:Octopus), (se:Octopus)
WHERE nw.y + 1 = se.y AND nw.x + 1 = se.x
CREATE (nw)-[:NEXT_TO {dir: "diagonal", gives_energy: 0}]->(se)
CREATE (se)-[:NEXT_TO {dir: "diagonal", gives_energy: 0}]->(nw);
// create antidiagonal rels
MATCH (sw:Octopus), (ne:Octopus)
WHERE sw.y - 1 = ne.y AND sw.x + 1 = ne.x
CREATE (sw)-[:NEXT_TO {dir: "antidiagonal", gives_energy: 0}]->(ne)
CREATE (ne)-[:NEXT_TO {dir: "antidiagonal", gives_energy: 0}]->(sw);

// 100 rounds, one transaction each (apoc.cypher.runMany + runFile('flashWave.cypher') inlined).
// flashWave was an apoc.periodic.commit inside the round's transaction: CALL IN TRANSACTIONS cannot nest,
// so the waves are an UNWIND of plain CALL subqueries (a wave with nothing left to flash is a no-op).
CYPHER 25
UNWIND range(1, 100) AS round
CALL (round) {
    MATCH (o:Octopus)
    SET o:NotFlashed
    SET o.energy = o.energy + 1
    WITH count(*) AS _
    UNWIND range(1, 100) AS wave
    CALL (wave) {
        CALL {
            MATCH (o:Octopus:NotFlashed)
            WHERE o.energy > 9
            SET o.energy = 0
            SET o.flashes = o.flashes + 1
            REMOVE o:NotFlashed
            SET o:JustFlashed
            WITH o
            MATCH (o)-[r:NEXT_TO]->()
            SET r.gives_energy = 1
        }
        CALL {
            MATCH (o:Octopus:NotFlashed)<-[r:NEXT_TO]-()
            WHERE r.gives_energy > 0
            WITH sum(r.gives_energy) AS energy, o
            SET o.energy = o.energy + energy
        }
        CALL {
            MATCH ()-[r:NEXT_TO]->()
            WHERE r.gives_energy > 0
            SET r.gives_energy = 0
        }
        CALL {
          MATCH (o:Octopus) WHERE o:JustFlashed
          REMOVE o:JustFlashed
          RETURN count(o) AS limit
        }
        RETURN limit
    }
    RETURN sum(limit) AS flashed
} IN TRANSACTIONS OF 1 ROW
RETURN sum(flashed) AS _;

MATCH (n:Octopus) WHERE n.flashes > 0 RETURN sum(n.flashes) AS part1;

// part 2: same step, in the fixed-point loop; the step where every energy is 0 fails (1/0) and is rolled back
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
    MATCH (o:Octopus)
    SET o:NotFlashed
    SET o.energy = o.energy + 1
    WITH count(*) AS _
    UNWIND range(1, 100) AS wave
    CALL (wave) {
        CALL {
            MATCH (o:Octopus:NotFlashed)
            WHERE o.energy > 9
            SET o.energy = 0
            SET o.flashes = o.flashes + 1
            REMOVE o:NotFlashed
            SET o:JustFlashed
            WITH o
            MATCH (o)-[r:NEXT_TO]->()
            SET r.gives_energy = 1
        }
        CALL {
            MATCH (o:Octopus:NotFlashed)<-[r:NEXT_TO]-()
            WHERE r.gives_energy > 0
            WITH sum(r.gives_energy) AS energy, o
            SET o.energy = o.energy + energy
        }
        CALL {
            MATCH ()-[r:NEXT_TO]->()
            WHERE r.gives_energy > 0
            SET r.gives_energy = 0
        }
        CALL {
          MATCH (o:Octopus) WHERE o:JustFlashed
          REMOVE o:JustFlashed
          RETURN count(o) AS limit
        }
        RETURN limit
    }
    WITH sum(limit) AS flashed
    MATCH (o:Octopus) WHERE o.energy <> 0
    RETURN CASE count(o) WHEN 0 THEN 1/0 ELSE count(o) END AS left
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN 100 + count(*) + 1 AS part2;
