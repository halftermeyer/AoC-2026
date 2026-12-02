// Advent of Code 2015 - Day 19: Medicine for Rudolph
// https://adventofcode.com/2015/day/19
// Part 1: apply every rule at every position where its left side occurs, count the distinct molecules.
// Part 2: a search is not needed. Counting elements (one capital letter each): every rule X => YZ adds one element;
// the rules that bring Rn ... Ar add two more (Rn, Ar) and each Y inside adds two (Y and one more element).
// Starting from e, which makes k elements in one step (k = 2 in real inputs, 1 in the page's example), the
// number of steps is  elements - k + 1 - #Rn - #Ar - 2 * #Y.
// Example 1 (examples/day19.txt) has no e rules, so its part 2 is null; example 2 is the part 2 example.

CYPHER 25
LET lines = [l IN split($data, '\n') WHERE trim(l) <> '' | trim(l)]
LET rules = [l IN lines WHERE l CONTAINS ' => ' | {a: split(l, ' => ')[0], b: split(l, ' => ')[1]}]
LET m = last(lines)
LET produced = coll.flatten([r IN rules |
  [p IN range(0, size(m) - size(r.a)) WHERE substring(m, p, size(r.a)) = r.a |
    substring(m, 0, p) + r.b + substring(m, p + size(r.a))]])
LET elements = size([c IN split(m, '') WHERE c =~ '[A-Z]'])
LET count = {Rn: (size(m) - size(replace(m, 'Rn', ''))) / 2,
             Ar: (size(m) - size(replace(m, 'Ar', ''))) / 2,
             Y: size(m) - size(replace(m, 'Y', ''))}
LET k = coll.min([r IN rules WHERE r.a = 'e' | size([c IN split(r.b, '') WHERE c =~ '[A-Z]'])])
RETURN size(coll.distinct(produced)) AS part1,
       elements - k + 1 - count.Rn - count.Ar - 2 * count.Y AS part2;
