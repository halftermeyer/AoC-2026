// Advent of Code 2021 - Day 7: The Treachery of Whales  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/7

// (LOAD CSV FIELDTERMINATOR ',' -> split; apoc.coll.toSet -> coll.distinct; apoc.coll.min/max -> coll.min/max)
// The original pipes positions x crabs (~2M rows on the real input) through
//   UNWIND positions AS position UNWIND crabs AS crab WITH position, abs(crab - position) AS fuel
//   RETURN position, sum(fuel) ...
// On Relate a 2-column WITH over ~2M rows fails with "single value of 256 MB" (see findings 2021-a),
// so the inner UNWIND + sum runs in a CALL subquery per position. Same arithmetic.
CYPHER 25
WITH split($data, ',') AS line
WITH [x IN line | toInteger(x)] AS crabs
WITH crabs, coll.distinct(crabs) as positions
WITH range(coll.min(positions), coll.max(positions)) as positions, crabs
UNWIND positions as position
CALL (position, crabs) {
  UNWIND crabs as crab
  WITH abs(crab - position) as fuel
  RETURN sum(fuel) AS totalFuel
}
RETURN position, totalFuel AS part1
ORDER BY part1 ASC LIMIT 1;

CYPHER 25
WITH split($data, ',') AS line
WITH [x IN line | toInteger(x)] AS crabs
WITH crabs, coll.distinct(crabs) as positions
WITH range(coll.min(positions), coll.max(positions)) as positions, crabs
UNWIND positions as position
CALL (position, crabs) {
  UNWIND crabs as crab
  WITH abs(crab - position) as dist
  WITH dist, toInteger((dist*(dist+1))/2) as fuel
  RETURN sum(fuel) AS totalFuel
}
RETURN position, totalFuel AS part2
ORDER BY part2 ASC LIMIT 1;
