// Advent of Code 2015 - Day 24: It Hangs in the Balance
// https://adventofcode.com/2015/day/24
// The first group has the fewest packages: try k = 1, 2, ... (from the smallest k whose k heaviest packages reach
// the target weight). The k-package groups summing to the target are built index by index (weights in decreasing
// order, pruned when the heaviest remaining packages cannot reach the target); the smallest product wins among
// the groups whose leftover packages still contain a group of the target weight (a subset-sum table).
// For 3 groups that check is exact; for 4 groups it is necessary only (the leftovers must hold 2 more groups).
// Example: weights 1-5 and 7-11 (part 1 = 99, part 2 = 44).

CYPHER 25
LET ws = coll.sort([x IN split($data, '\n') WHERE trim(x) <> '' | -toInteger(trim(x))])
LET w = [x IN ws | -x]
LET n = size(w)
LET T = reduce(t = 0, x IN w | t + x) / 3
LET pre = reduce(acc = [0], x IN w | acc + [acc[-1] + x])
// smallest k whose first group can reach T (weights sorted in decreasing order)
LET k0 = head([k IN range(1, n) WHERE pre[k] >= T])
RETURN reduce(res = null, k IN range(k0, n) |
  CASE WHEN res IS NOT NULL THEN res ELSE
    // groups of k packages summing to T: [last index, sum, product, chosen indices]; a branch is cut when
    // the rest of the group, even with the heaviest weights left, cannot reach T
    head([g IN coll.sort([g IN reduce(fr = [[-1, 0, 1, []]], d IN range(1, k) |
        coll.flatten([p IN fr | [i IN range(p[0] + 1, n - 1 - (k - d))
          WHERE p[1] + w[i] <= T AND p[1] + w[i] + pre[i + 1 + k - d] - pre[i + 1] >= T
          | [i, p[1] + w[i], p[2] * w[i], p[3] + [i]]]]))
        WHERE g[1] = T | [g[2], g[3]]])
      // the other packages must hold a group of weight T too (for 3 groups that also settles the third)
      WHERE reduce(r = [true] + [s IN range(1, T) | false], x IN [i IN range(0, n - 1) WHERE NOT i IN g[1] | w[i]] |
              [s IN range(0, T) | r[s] OR (s >= x AND r[s - x])])[T]
      | g[0]])
  END) AS part1;

CYPHER 25
LET ws = coll.sort([x IN split($data, '\n') WHERE trim(x) <> '' | -toInteger(trim(x))])
LET w = [x IN ws | -x]
LET n = size(w)
LET T = reduce(t = 0, x IN w | t + x) / 4
LET pre = reduce(acc = [0], x IN w | acc + [acc[-1] + x])
// smallest k whose first group can reach T (weights sorted in decreasing order)
LET k0 = head([k IN range(1, n) WHERE pre[k] >= T])
RETURN reduce(res = null, k IN range(k0, n) |
  CASE WHEN res IS NOT NULL THEN res ELSE
    // groups of k packages summing to T: [last index, sum, product, chosen indices]; a branch is cut when
    // the rest of the group, even with the heaviest weights left, cannot reach T
    head([g IN coll.sort([g IN reduce(fr = [[-1, 0, 1, []]], d IN range(1, k) |
        coll.flatten([p IN fr | [i IN range(p[0] + 1, n - 1 - (k - d))
          WHERE p[1] + w[i] <= T AND p[1] + w[i] + pre[i + 1 + k - d] - pre[i + 1] >= T
          | [i, p[1] + w[i], p[2] * w[i], p[3] + [i]]]]))
        WHERE g[1] = T | [g[2], g[3]]])
      // the other packages must hold a group of weight T too (for 3 groups that also settles the third)
      WHERE reduce(r = [true] + [s IN range(1, T) | false], x IN [i IN range(0, n - 1) WHERE NOT i IN g[1] | w[i]] |
              [s IN range(0, T) | r[s] OR (s >= x AND r[s - x])])[T]
      | g[0]])
  END) AS part2;
