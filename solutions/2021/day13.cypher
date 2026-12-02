// Advent of Code 2021 - Day 13: Transparent Origami  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/13
// Part 2 answer is the folded sheet as text (8 capital letters to read), as in the original.

// (Neo4j 4 'CREATE BTREE INDEX' -> plain composite range index)
CREATE INDEX dot_coords IF NOT EXISTS FOR (n:Dot) ON (n.x, n.y, n.fold);

MATCH (n) DETACH DELETE n;

// (LOAD CSV -> split($data); a dot line has 2 CSV fields)
UNWIND split($data, '\n') AS line
WITH split(line, ',') AS dot
WITH dot
WHERE size(dot) = 2
WITH [coord IN dot | toInteger(coord)] AS dot
CREATE (:Dot {x: dot[0], y: dot[1], fold: 0});

// (apoc.periodic.iterate batchSize 1 -> CALL IN TRANSACTIONS OF 1 ROW;
//  linenumber() - 959 (hard-coded input size) -> rank among the fold lines)
CYPHER 25
LET folds = [l IN split($data, '\n') WHERE l STARTS WITH 'fold']
UNWIND range(0, size(folds) - 1) AS ix
WITH split(split(folds[ix], ' ')[2], '=') AS fold, ix + 1 AS folding_step
WITH [fold[0], toInteger(fold[1])] AS fold, folding_step
WITH fold[0] AS coord, fold[1] AS val, folding_step
CALL (coord, val, folding_step) {
  MATCH (d:Dot)
  WHERE d.fold = folding_step - 1
  WITH d, coord, val, folding_step,
  CASE d[coord] > val
      WHEN true THEN
          CASE coord
              WHEN 'x' THEN {x: 2 * val - d.x, y: d.y, fold: folding_step}
              ELSE {x: d.x, y:2 * val - d.y, fold: folding_step}
          END
      ELSE
          {x: d.x, y: d.y, fold: folding_step}
  END AS new_dot
  MERGE (new:Dot {x: new_dot.x, y: new_dot.y, fold: new_dot.fold})
  MERGE (d)-[:FOLDS_TO {step: folding_step}]->(new)
} IN TRANSACTIONS OF 1 ROW
RETURN count(*) AS _;

// part 1

MATCH (d:Dot) WHERE d.fold = 1 RETURN count(*) AS part1;

// part 2
// (apoc.custom.asFunction('pixelFromDotCoordsAndFold', ...) -> inline EXISTS subquery;
//  apoc.text.join -> string.join)
CYPHER 25
MATCH (d:Dot)
WITH max(d.fold) AS fold
MATCH (d:Dot) WHERE d.fold = fold
WITH max(d.x) AS max_x, max(d.y) AS max_y, fold
RETURN string.join([
  y IN range(0,max_y) |
    string.join([x IN range(0,max_x) |
      CASE WHEN EXISTS { MATCH (d:Dot {x: x, y: y, fold: fold}) } THEN "#" ELSE " " END], '')], '\n') AS part2;
