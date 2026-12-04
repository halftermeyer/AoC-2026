// Advent of Code 2026 - Day 4, exploratory variant: the same solution with local functions.
// DEFINE FUNCTION is a Relate preview (local-callables). A function's body returns one value
// (LIMIT 1 or an aggregate), it can't call itself, and it only exists in its own statement.
// @preview local-callables

// part 1
DEFINE FUNCTION fits(s, p) {
  // in every slot i < p, the known colors at i, i + p, i + 2p, ... agree
  UNWIND range(0, p - 1) AS i
  WITH [j IN range(i, size(s) - 1, p) WHERE s[j] <> '?' | s[j]] AS known
  RETURN min(CASE WHEN all(c IN known WHERE c = known[0]) THEN 1 ELSE 0 END) = 1 AS ok
}
DEFINE FUNCTION cost(s) {
  // the shortest instruction list that prints the barcode
  UNWIND range(1, size(s)) AS p
  WITH p WHERE fits(s, p)
  RETURN p LIMIT 1
}
UNWIND [l IN split($data, '\n') WHERE l <> ''] AS line
RETURN sum(cost(split(line, ''))) AS part1;

// part 2: the lines are one barcode. clash(s, known, p) is true when some known color differs from the next known
// color of its slot; any() stops at the first one. The periods are tried in order and the CASE skips the rest once
// one works. (A pipeline written as UNWIND periods, WHERE NOT clash, RETURN p LIMIT 1 would be the natural shape,
// but Relate 1.5.0 evaluates every row before LIMIT: it times out here. FEEDBACK-2015-2023.md 3.10.)
DEFINE FUNCTION clash(s, known, p) {
  RETURN any(j IN known WHERE
    reduce(c = null, q IN [head([q IN range(j + p, size(s) - 1, p) WHERE s[q] <> '?'])] |
      q IS NOT NULL AND s[q] <> s[j])) AS found LIMIT 1
}
LET s = split(replace($data, '\n', ''), '')
LET known = [j IN range(0, size(s) - 1) WHERE s[j] <> '?']
RETURN reduce(best = null, p IN range(1, size(s)) |
  CASE WHEN best IS NOT NULL THEN best WHEN NOT clash(s, known, p) THEN p END) AS part2;
