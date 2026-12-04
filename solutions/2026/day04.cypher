// Advent of Code 2026 - Day 4: Perilous Pier
// https://adventofcode.com/2026/day/4
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: the six barcodes of the puzzle (part 1 = 3 + 2 + 5 + 4 + 1 + 1 = 16).
// Example 2: the part 2 document, one barcode once the newlines are removed (part 2 = 16).
// Variants: day04.graph.cypher (conflicts as relationships), day04.local-callables.cypher (Relate preview).

// part 1: the printer repeats p instructions, so position j prints instruction j % p. A period p works when, in each
// slot i < p, the known colors at i, i + p, i + 2p, ... all agree; the cost of a barcode is its smallest such p.
LET barcodes = [l IN split($data, '\n') WHERE l <> '']
RETURN reduce(total = 0, line IN barcodes | total +
  reduce(cost = null, s IN [split(line, '')] |
    head([p IN range(1, size(s)) WHERE all(i IN range(0, p - 1) WHERE
      reduce(seen = null, known IN [[j IN range(i, size(s) - 1, p) WHERE s[j] <> '?' | s[j]]] |
        all(c IN known WHERE c = known[0])))]))
) AS part1;

// part 2: the lines are one barcode (about 20,000 colors), so the periods are tried in order and the search stops at
// the first one that works (the CASE skips the rest). A period fails as soon as some known color differs from the
// next known color of its slot (j + p, j + 2p, ...): any() stops at the first such clash, which comes early for
// every wrong period.
LET s = split(replace($data, '\n', ''), '')
LET n = size(s)
LET known = [j IN range(0, n - 1) WHERE s[j] <> '?']
RETURN reduce(best = null, p IN range(1, n) |
  CASE WHEN best IS NOT NULL THEN best
       WHEN NOT any(j IN known WHERE
              reduce(clash = null, q IN [head([q IN range(j + p, n - 1, p) WHERE s[q] <> '?'])] |
                q IS NOT NULL AND s[q] <> s[j]))
       THEN p END
) AS part2;
