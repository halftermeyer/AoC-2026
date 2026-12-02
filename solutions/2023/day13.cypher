// Advent of Code 2023 - Day 13: Point of Incidence
// https://adventofcode.com/2023/day/13
// No graph: each pattern is a list of rows, its columns a list of transposed rows. For every candidate line k the
// number of differing cells over the mirrored row pairs is counted; part 1 wants 0 differences, part 2 exactly 1
// (the smudge). Score: columns to the left + 100 * rows above.

CYPHER 25
UNWIND split($data, '\n\n') AS block
LET rows = [r IN split(block, '\n') | split(r, '')]
LET cols = [j IN range(0, size(rows[0]) - 1) | [r IN rows | r[j]]]
// diffs(grid)[k-1] = differing cells when reflecting across the line after row k
LET hd = [k IN range(1, size(rows) - 1) |
          reduce(d = 0, i IN range(0, coll.min([k, size(rows) - k]) - 1) |
            d + size([j IN range(0, size(rows[0]) - 1) WHERE rows[k - 1 - i][j] <> rows[k + i][j]]))]
LET vd = [k IN range(1, size(cols) - 1) |
          reduce(d = 0, i IN range(0, coll.min([k, size(cols) - k]) - 1) |
            d + size([j IN range(0, size(cols[0]) - 1) WHERE cols[k - 1 - i][j] <> cols[k + i][j]]))]
RETURN sum(reduce(s = 0, k IN range(1, size(hd)) | s + CASE WHEN hd[k - 1] = 0 THEN 100 * k ELSE 0 END)
         + reduce(s = 0, k IN range(1, size(vd)) | s + CASE WHEN vd[k - 1] = 0 THEN k ELSE 0 END)) AS part1,
       sum(reduce(s = 0, k IN range(1, size(hd)) | s + CASE WHEN hd[k - 1] = 1 THEN 100 * k ELSE 0 END)
         + reduce(s = 0, k IN range(1, size(vd)) | s + CASE WHEN vd[k - 1] = 1 THEN k ELSE 0 END)) AS part2;
