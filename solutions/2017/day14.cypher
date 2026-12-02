// Advent of Code 2017 - Day 14: Disk Defragmentation
// https://adventofcode.com/2017/day/14
// CS: Knot hash (2017 day 10) per row; list kept rotated so the current position is index 0 | Graph: none

CYPHER 25
LET key = trim($data)
LET printable = split(' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~', '')
UNWIND range(0, 127) AS row
LET lengths = [ch IN split(key + '-' + toString(row), '') | coll.indexOf(printable, ch) + 32] + [17, 31, 73, 47, 23]
LET allLengths = reduce(acc = [], r IN range(1, 64) | acc + lengths)
// l[0] is the element at the current position; rot is that absolute position
LET st = reduce(s = {l: range(0, 255), rot: 0, skip: 0}, len IN allLengths |
  head([l2 IN [reverse(s.l[0..len]) + s.l[len..]] |
    head([k IN [(len + s.skip) % 256] | {l: l2[k..] + l2[0..k], rot: (s.rot + k) % 256, skip: s.skip + 1}])]))
LET cut = (256 - st.rot) % 256
LET sparse = st.l[cut..] + st.l[0..cut]
LET dense = [block IN range(0, 15) |
  reduce(x = 0, i IN range(block*16, block*16+15) |
    reduce(r = 0, b IN range(0, 7) |
      r + CASE WHEN (x / toInteger(2^b)) % 2 <> (sparse[i] / toInteger(2^b)) % 2 THEN toInteger(2^b) ELSE 0 END))]
LET bits = reduce(acc = [], d IN dense | acc + [b IN range(7, 0, -1) | (d / toInteger(2^b)) % 2])
WITH row, bits ORDER BY row
WITH reduce(g = [], b IN collect(bits) | g + b) AS grid
LET part1 = reduce(c = 0, b IN grid | c + b)
// regions: every used square takes the smallest label among itself and its used neighbours, to a fixed point
LET nbrs = [i IN range(0, 16383) | CASE WHEN grid[i] = 1 THEN
  [j IN [i - 128, i + 128] + CASE WHEN i % 128 > 0 THEN [i - 1] ELSE [] END + CASE WHEN i % 128 < 127 THEN [i + 1] ELSE [] END
   WHERE j >= 0 AND j < 16384 AND grid[j] = 1] ELSE [] END]
LET labels = reduce(s = {lab: [i IN range(0, 16383) | CASE WHEN grid[i] = 1 THEN i ELSE -1 END], done: false}, _ IN range(1, 16384) |
  CASE WHEN s.done THEN s ELSE
    head([nl IN [[i IN range(0, 16383) | CASE WHEN s.lab[i] < 0 THEN -1 ELSE coll.min([s.lab[i]] + [j IN nbrs[i] | s.lab[j]]) END]] |
      {lab: nl, done: nl = s.lab}])
  END).lab
LET part2 = size(coll.distinct([x IN labels WHERE x >= 0]))
RETURN part1, part2;
