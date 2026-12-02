// Advent of Code 2026 - Day 2, exploratory variant: the same solution with a local function.
// DEFINE FUNCTION is a Relate preview (local-callables). A function's body returns one value
// (LIMIT 1 or an aggregate), it can't call itself, and it only exists in its own statement.
// @preview local-callables

// part 1
DEFINE FUNCTION dist(from, to) {
  // how far to the next waypoint of color `to`, standing on color `from` (a full lap if equal)
  RETURN (string.indexOf("roygbv", to) - string.indexOf("roygbv", from) + 5) % 6 + 1 AS d LIMIT 1
}
RETURN reduce(s = {at: 'r', total: 0}, c IN split($data, '') |
  {at: c, total: s.total + dist(s.at, c)}).total AS part1;

// part 2: greedy, always the furthest move still available
DEFINE FUNCTION furthest(pos, left) {
  // the longest move from position `pos` that lands on a color still in `left`: try 6, 5, ... 1
  UNWIND range(6, 1, -1) AS d
  WITH d WHERE left[(pos + d) % 6] > 0
  RETURN d LIMIT 1
}
LET chars = split($data, '')
RETURN reduce(s = {pos: 0, total: 0, left: [c IN split("roygbv", '') | size([x IN chars WHERE x = c])]},
              step IN range(1, size(chars)) |
  head([d IN [furthest(s.pos, s.left)] |
    {pos: (s.pos + d) % 6,
     total: s.total + d,
     left: [i IN range(0, 5) | s.left[i] - CASE i WHEN (s.pos + d) % 6 THEN 1 ELSE 0 END]}])
).total AS part2;
