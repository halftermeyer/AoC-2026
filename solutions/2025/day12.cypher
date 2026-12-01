// Advent of Code 2025 - Day 12  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/12
// The solution sorts regions into "obviously won't fit" and "obviously fits" (3x3 blocks).
// Real inputs have no region in between, so part1 = the regions that obviously fit.
// The example is the hard case: none of its 3 regions is obvious, so part1 is null there
// (the expected answer, 2, needs a real packing search).

CYPHER 25

// compute minimal amount of space to store a given present
LET hash_per_shape = [shape IN split($data, '\n\n')[..-1]| size([c IN split(shape,'') WHERE c = '#'])]

// compute obious lack of space -- minimal amount of space > area of the grid
WITH [line IN split(split($data, '\n\n')[-1], '\n') |
  toInteger(split(line, 'x')[0]) * toInteger(split(split(line, ':')[0],'x')[1])
      < reduce(acc=0,
        n IN [ix IN range(0, size(split(line, ' ')[1..])-1)|
          toInteger(split(line, ' ')[1..][ix]) * toInteger(hash_per_shape[ix])]|acc+n
              )
        ] AS nok_t,
  // compute obious fit -- 9 x nb of present < area of the grid
 [line IN split(split($data, '\n\n')[-1], '\n') |
  3*(toInteger(split(line, 'x')[0])/3) * 3*(toInteger(split(split(line, ':')[0],'x')[1])/3)
      >= 9 * reduce(acc=0, n IN [i IN split(line, ' ')[1..]| toInteger(i)]|acc+n)] as ok_t
RETURN
  any(ix IN range(0, size(ok_t)-1) WHERE NOT (nok_t[ix] OR ok_t[ix])) AS some_edge_cases_to_decide,//false on my input
  size([b IN nok_t WHERE b]) AS wont_fit_obviously,
  size([b IN ok_t WHERE b]) AS will_fit_obviously,
  // part 1 is will_fit_obviously when no edge case is left to decide
  CASE WHEN all(ix IN range(0, size(ok_t)-1) WHERE nok_t[ix] OR ok_t[ix])
       THEN size([b IN ok_t WHERE b]) END AS part1;
