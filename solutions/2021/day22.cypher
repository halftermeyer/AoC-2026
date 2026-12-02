// Advent of Code 2021 - Day 22: Reactor Reboot  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/22
// Part 1 as in the original (one :Cube node per cube of the -50..50 region).
// Part 2 (new, not in the original): signed cuboids in one reduce: each step adds the intersections of its
// cuboid with every signed cuboid so far, with the opposite sign, then itself (sign +1) if it is "on".
// Example = the larger part 1 example (590784); example 2 = the part 2 example (2758514936282235).

// (apoc.periodic.commit batched delete -> CALL IN TRANSACTIONS)
MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 1000 ROWS;

// (LOAD CSV FIELDTERMINATOR '#' + linenumber() -> split($data) + index;
//  apoc.text.regexGroups -> split; apoc.map.fromLists / apoc.map.setEntry -> map literal)
CYPHER 25
LET lines = split($data, '\n')
UNWIND range(0, size(lines) - 1) AS ix
WITH lines[ix] AS line, ix + 1 AS num
WITH split(line, ' ') AS mode_ranges, num
WITH mode_ranges, mode_ranges[0] AS mode, [r IN split(mode_ranges[1], ',') | [b IN split(substring(r, 2), '..') | toInteger(b)]] AS r, num
WITH {line: mode + ' ' + mode_ranges[1], mode: mode, number: num,
      x_from: r[0][0], x_to: r[0][1], y_from: r[1][0], y_to: r[1][1], z_from: r[2][0], z_to: r[2][1]} AS line
CREATE (step:Step)
SET step += line
RETURN count(step) AS steps;

// (the original's composite index cube_coords_state (x, y, z, state) is dropped: with slices created and
// deleted in turn it slows down as it churns (see findings); without it the example runs in 35 s instead of
// 43 s and peaks at 416 MB instead of 778 MB)

// The original creates the 101^3 cubes with three nested FOREACH in one statement: Relate stops it with
// NestedEvaluationBudgetExceeded (1,000,000 passes per statement), and ~1M cubes take ~1.3 GB anyway.
// So the region is processed one x-slice (101 x 101 cubes) per transaction: create the slice, apply
// the steps that cover x in order (the original's apoc.periodic.iterate body, unchanged), store the count of lit
// cubes on a :Slice node, delete the slice. Cut into 5 statements (CiT memory grows with its writes).
CYPHER 25
UNWIND range(-50, -31) AS x
CALL (x) {
  FOREACH (y IN range(-50, 50) |
    FOREACH (z IN range(-50, 50) |
      CREATE (:Cube {x: x, y: y, z: z, state: "off"})
    )
  )
  WITH x
  MATCH (s:Step) WHERE s.x_from <= x <= s.x_to
  WITH x, s ORDER BY s.number
  CALL (s) {
    MATCH (c:Cube)
    WHERE s.x_from <= c.x <= s.x_to
    AND s.y_from <= c.y <= s.y_to
    AND s.z_from <= c.z <= s.z_to
    AND c.state = {off:'on', on:'off'}[s.mode]
    SET c.state = s.mode
  }
  WITH x, count(*) AS _
  CALL (x) {
    MATCH (c:Cube {state: "on"})
    WITH count(c) AS on
    CREATE (:Slice {x: x, on: on})
  }
  CALL {
    MATCH (c:Cube) DETACH DELETE c
  }
} IN TRANSACTIONS OF 1 ROW;

CYPHER 25
UNWIND range(-30, -11) AS x
CALL (x) {
  FOREACH (y IN range(-50, 50) |
    FOREACH (z IN range(-50, 50) |
      CREATE (:Cube {x: x, y: y, z: z, state: "off"})
    )
  )
  WITH x
  MATCH (s:Step) WHERE s.x_from <= x <= s.x_to
  WITH x, s ORDER BY s.number
  CALL (s) {
    MATCH (c:Cube)
    WHERE s.x_from <= c.x <= s.x_to
    AND s.y_from <= c.y <= s.y_to
    AND s.z_from <= c.z <= s.z_to
    AND c.state = {off:'on', on:'off'}[s.mode]
    SET c.state = s.mode
  }
  WITH x, count(*) AS _
  CALL (x) {
    MATCH (c:Cube {state: "on"})
    WITH count(c) AS on
    CREATE (:Slice {x: x, on: on})
  }
  CALL {
    MATCH (c:Cube) DETACH DELETE c
  }
} IN TRANSACTIONS OF 1 ROW;

CYPHER 25
UNWIND range(-10, 9) AS x
CALL (x) {
  FOREACH (y IN range(-50, 50) |
    FOREACH (z IN range(-50, 50) |
      CREATE (:Cube {x: x, y: y, z: z, state: "off"})
    )
  )
  WITH x
  MATCH (s:Step) WHERE s.x_from <= x <= s.x_to
  WITH x, s ORDER BY s.number
  CALL (s) {
    MATCH (c:Cube)
    WHERE s.x_from <= c.x <= s.x_to
    AND s.y_from <= c.y <= s.y_to
    AND s.z_from <= c.z <= s.z_to
    AND c.state = {off:'on', on:'off'}[s.mode]
    SET c.state = s.mode
  }
  WITH x, count(*) AS _
  CALL (x) {
    MATCH (c:Cube {state: "on"})
    WITH count(c) AS on
    CREATE (:Slice {x: x, on: on})
  }
  CALL {
    MATCH (c:Cube) DETACH DELETE c
  }
} IN TRANSACTIONS OF 1 ROW;

CYPHER 25
UNWIND range(10, 29) AS x
CALL (x) {
  FOREACH (y IN range(-50, 50) |
    FOREACH (z IN range(-50, 50) |
      CREATE (:Cube {x: x, y: y, z: z, state: "off"})
    )
  )
  WITH x
  MATCH (s:Step) WHERE s.x_from <= x <= s.x_to
  WITH x, s ORDER BY s.number
  CALL (s) {
    MATCH (c:Cube)
    WHERE s.x_from <= c.x <= s.x_to
    AND s.y_from <= c.y <= s.y_to
    AND s.z_from <= c.z <= s.z_to
    AND c.state = {off:'on', on:'off'}[s.mode]
    SET c.state = s.mode
  }
  WITH x, count(*) AS _
  CALL (x) {
    MATCH (c:Cube {state: "on"})
    WITH count(c) AS on
    CREATE (:Slice {x: x, on: on})
  }
  CALL {
    MATCH (c:Cube) DETACH DELETE c
  }
} IN TRANSACTIONS OF 1 ROW;

CYPHER 25
UNWIND range(30, 50) AS x
CALL (x) {
  FOREACH (y IN range(-50, 50) |
    FOREACH (z IN range(-50, 50) |
      CREATE (:Cube {x: x, y: y, z: z, state: "off"})
    )
  )
  WITH x
  MATCH (s:Step) WHERE s.x_from <= x <= s.x_to
  WITH x, s ORDER BY s.number
  CALL (s) {
    MATCH (c:Cube)
    WHERE s.x_from <= c.x <= s.x_to
    AND s.y_from <= c.y <= s.y_to
    AND s.z_from <= c.z <= s.z_to
    AND c.state = {off:'on', on:'off'}[s.mode]
    SET c.state = s.mode
  }
  WITH x, count(*) AS _
  CALL (x) {
    MATCH (c:Cube {state: "on"})
    WITH count(c) AS on
    CREATE (:Slice {x: x, on: on})
  }
  CALL {
    MATCH (c:Cube) DETACH DELETE c
  }
} IN TRANSACTIONS OF 1 ROW;

MATCH (sl:Slice) RETURN sum(sl.on) AS part1;

// Part 2
CYPHER 25
LET steps = [line IN split($data, '\n') WHERE size(line) > 0 |
  [CASE WHEN line STARTS WITH 'on' THEN 1 ELSE 0 END] +
  reduce(acc = [], r IN split(split(line, ' ')[1], ',') | acc + [b IN split(substring(r, 2), '..') | toInteger(b)])]
LET signed = reduce(cs = [], st IN steps |
  cs + [c IN cs WHERE c[1] <= st[2] AND st[1] <= c[2] AND c[3] <= st[4] AND st[3] <= c[4] AND c[5] <= st[6] AND st[5] <= c[6] |
          [-c[0],
           CASE WHEN c[1] > st[1] THEN c[1] ELSE st[1] END, CASE WHEN c[2] < st[2] THEN c[2] ELSE st[2] END,
           CASE WHEN c[3] > st[3] THEN c[3] ELSE st[3] END, CASE WHEN c[4] < st[4] THEN c[4] ELSE st[4] END,
           CASE WHEN c[5] > st[5] THEN c[5] ELSE st[5] END, CASE WHEN c[6] < st[6] THEN c[6] ELSE st[6] END]]
     + CASE WHEN st[0] = 1 THEN [st] ELSE [] END)
RETURN reduce(v = 0, c IN signed | v + c[0] * (c[2] - c[1] + 1) * (c[4] - c[3] + 1) * (c[6] - c[5] + 1)) AS part2;
