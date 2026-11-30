// Advent of Code 2025 - Day 2  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/2

CYPHER 25
LET ranges_t = [rg IN split($data, ',') | [bd IN split(rg, '-') | bd] ]
LET ranges = [rg IN ranges_t | {
  first_id: toInteger(rg[0]),
  last_id:  toInteger(rg[1]),
  first_search_bd: CASE size(rg[0]) % 2
                     WHEN 0 THEN toInteger(left(rg[0], size(rg[0])/2))
                     ELSE toInteger(10^(size(rg[0])/2)) END,
  last_search_bd:  CASE size(rg[1]) % 2
                     WHEN 0 THEN toInteger(left(rg[1], size(rg[1])/2))
                     ELSE toInteger(10^(size(rg[0])/2) - 1) END
}]

RETURN reduce(part1 = 0,
  rg IN ranges |
  part1 +
  reduce(sum_doubles = 0,
    ix IN range(rg.first_search_bd, rg.last_search_bd) |
    sum_doubles +
      CASE WHEN rg.first_id <= toInteger(toString(ix) + toString(ix)) <= rg.last_id
           THEN toInteger(toString(ix) + toString(ix))
           ELSE 0 END
  )
) AS part1;

CYPHER 25
// parse input
LET ranges_t = [rg IN split($data, ',') | [bd IN split(rg, '-') | bd] ]
LET ranges = [rg IN ranges_t | {
  first_id: toInteger(rg[0]),
  last_id:  toInteger(rg[1])
}]

RETURN ranges

NEXT

// compute max bound
LET max_bd = head(collect { UNWIND ranges AS rg RETURN rg.last_id AS max_bd ORDER BY max_bd DESC LIMIT 1 })
RETURN max_bd, ranges

NEXT

// bound search space
RETURN
  max_bd,
  ranges,
  CASE size(toString(max_bd)) % 2
    WHEN 0 THEN toInteger(left(toString(max_bd), size(toString(max_bd))/2))
    ELSE toInteger(10^(size(toString(max_bd))/2) - 1) END AS last_search_bd,
  size(toString(max_bd)) AS max_length

NEXT

// brute-force find invalid keys
RETURN reduce(invalid_keys = [],
  k IN range(1, last_search_bd) |
    invalid_keys +
    reduce(k_invalid_keys = [],
      times IN range(2, toInteger(ceil(max_length / toFloat(size(toString(k)))))) |
        k_invalid_keys +
        CASE WHEN any(rg IN ranges
                 WHERE rg.first_id <= toInteger(reduce(inval="", _ IN range(1,times) | inval + toString(k))) <= rg.last_id)
          THEN [toInteger(reduce(inval="", _ IN range(1,times) | inval + toString(k)))]
          ELSE [] END
    )
) AS invalid_keys

NEXT

// sum unique keys
UNWIND invalid_keys AS ik
WITH DISTINCT ik
RETURN sum(ik) AS part2;
