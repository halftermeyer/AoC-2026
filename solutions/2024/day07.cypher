// Advent of Code 2024 - Day 7: Bridge Repair
// https://adventofcode.com/2024/day/7
// $data = puzzle input. Statements end with ';' at end of line.
// No graph: work backwards from the test value. Undoing the last operator on value t with number a gives
// t - a (if not negative), t / a (if a divides t) and, for part 2's ||, t without a's digits at its end (if t
// ends with them). The equation holds when the first number is among the values left at the end.

// part 1
CYPHER 25
UNWIND split($data, '\n') AS line
WITH line WHERE line CONTAINS ':'
LET target = toInteger(split(line, ':')[0])
LET nums = [x IN split(trim(split(line, ':')[1]), ' ') WHERE x <> '' | toInteger(x)]
LET left = reduce(ts = [target], i IN range(size(nums) - 1, 1, -1) | coll.flatten([t IN ts |
  [v IN [t - nums[i]] WHERE v >= 0] +
  CASE WHEN t % nums[i] = 0 THEN [t / nums[i]] ELSE [] END]))
WITH target WHERE nums[0] IN left
RETURN sum(target) AS part1;

// part 2
CYPHER 25
UNWIND split($data, '\n') AS line
WITH line WHERE line CONTAINS ':'
LET target = toInteger(split(line, ':')[0])
LET nums = [x IN split(trim(split(line, ':')[1]), ' ') WHERE x <> '' | toInteger(x)]
LET left = reduce(ts = [target], i IN range(size(nums) - 1, 1, -1) | coll.flatten([t IN ts |
  [v IN [t - nums[i]] WHERE v >= 0] +
  CASE WHEN t % nums[i] = 0 THEN [t / nums[i]] ELSE [] END +
  CASE WHEN size(toString(t)) > size(toString(nums[i])) AND toString(t) ENDS WITH toString(nums[i])
       THEN [toInteger(left(toString(t), size(toString(t)) - size(toString(nums[i]))))] ELSE [] END]))
WITH target WHERE nums[0] IN left
RETURN sum(target) AS part2;
