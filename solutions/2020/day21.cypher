// Advent of Code 2020 - Day 21: Allergen Assessment
// https://adventofcode.com/2020/day/21
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 5, part 2 = mxmxvkd,sqjhc,fvjkl.
// An allergen's ingredient is in every food that lists the allergen: candidates = intersection of those
// foods' ingredients. Part 1 counts the ingredients that are nobody's candidate; part 2 resolves the
// candidates by elimination (an allergen with one candidate left takes it from the others).

CYPHER 25
LET foods = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [split(trim(split(l, ' (contains ')[0]), ' '), split(replace(split(l, ' (contains ')[1], ')', ''), ', ')]]
LET allergens = coll.sort(coll.distinct(coll.flatten([f IN foods | f[1]])))
LET cands = [a IN allergens | [a, reduce(c = null, f IN [f IN foods WHERE a IN f[1]] |
  CASE WHEN c IS NULL THEN f[0] ELSE [i IN c WHERE i IN f[0]] END)]]
LET risky = coll.distinct(coll.flatten([c IN cands | c[1]]))
LET resolved = reduce(cs = cands, pass IN range(1, size(allergens)) |
  [c IN cs | CASE WHEN size(c[1]) = 1 THEN c ELSE
    [c[0], [i IN c[1] WHERE NOT i IN coll.flatten([d IN cs WHERE size(d[1]) = 1 | d[1]])]] END])
RETURN reduce(s = 0, f IN foods | s + size([i IN f[0] WHERE NOT i IN risky])) AS part1,
       string.join([c IN resolved | c[1][0]], ',') AS part2;
