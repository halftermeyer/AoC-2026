// Advent of Code 2023 - Day 7: Camel Cards
// https://adventofcode.com/2023/day/7
// Example: part 1 = 6440, part 2 = 5905.
// No graph: each hand gets one integer sort key. The type is the sum of the squared group sizes
// (five 25, four 17, full house 13, three 11, two pairs 9, one pair 7, high card 5: same order as the puzzle's),
// then the five card strengths as base-16 digits. Part 2: jokers join the largest other group and rank lowest.

// part 1
CYPHER 25
LET order = '23456789TJQKA'
UNWIND split(trim($data), '\n') AS line
LET cs = split(split(line, ' ')[0], ''), bid = toInteger(split(line, ' ')[1])
LET type = reduce(s = 0, c IN coll.distinct(cs) | s + size([x IN cs WHERE x = c]) * size([x IN cs WHERE x = c]))
LET key = reduce(k = type, c IN cs | k * 16 + string.indexOf(order, c))
WITH bid ORDER BY key
WITH collect(bid) AS bids
RETURN reduce(s = 0, i IN range(0, size(bids) - 1) | s + (i + 1) * bids[i]) AS part1;

// part 2
CYPHER 25
LET order = 'J23456789TQKA'
UNWIND split(trim($data), '\n') AS line
LET cs = split(split(line, ' ')[0], ''), bid = toInteger(split(line, ' ')[1])
LET others = [x IN cs WHERE x <> 'J']
LET groups = coll.sort([c IN coll.distinct(others) | size([x IN others WHERE x = c])])
// the jokers (5 - size(others)) join the largest group; five jokers make a five of a kind
LET sizes = CASE size(groups) WHEN 0 THEN [5] ELSE groups[..-1] + [groups[-1] + 5 - size(others)] END
LET type = reduce(s = 0, g IN sizes | s + g * g)
LET key = reduce(k = type, c IN cs | k * 16 + string.indexOf(order, c))
WITH bid ORDER BY key
WITH collect(bid) AS bids
RETURN reduce(s = 0, i IN range(0, size(bids) - 1) | s + (i + 1) * bids[i]) AS part2;
