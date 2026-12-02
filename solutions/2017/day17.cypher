// Advent of Code 2017 - Day 17: Spinlock
// https://adventofcode.com/2017/day/17
// CS: Circular buffer insertion; part 2 only tracks the position and the last value inserted at index 1,
// jumping over the runs of insertions that do not wrap around | Graph: none

CYPHER 25
LET step = toInteger(trim($data))
LET st = reduce(s = {buf: [0], pos: 0}, v IN range(1, 2017) |
  head([p IN [(s.pos + step) % v + 1] | {buf: s.buf[0..p] + [v] + s.buf[p..], pos: p}]))
LET part1 = st.buf[(st.pos + 1) % 2018]
// part 2: 0 always stays at index 0, so the value after it is the last one inserted at index 1.
// From position pos with v values in the buffer, the next k inserts do not wrap while pos + step + j*step < v
// (j < k), each moving pos by step + 1 and never landing on index 1: jump over them, then do one normal insert.
// state: [pos, v (next value to insert), value after 0]
LET last = coalesce($last, 50000000)
LET p2 = reduce(s = [0, 1, 0], o IN range(1, 100) |
  CASE WHEN s[1] > last THEN s ELSE
  reduce(s = s, i IN range(1, 1000) |
    CASE WHEN s[1] > last THEN s ELSE
      head([k IN [CASE WHEN s[1] - s[0] - step > 0
                   THEN coll.min([(s[1] - s[0] - step - 1) / step + 1, last + 1 - s[1]]) ELSE 0 END] |
        head([j IN [[s[0] + k * (step + 1), s[1] + k]] |
          CASE WHEN j[1] > last THEN [j[0], j[1], s[2]] ELSE
            head([np IN [(j[0] + step) % j[1] + 1] |
              [np, j[1] + 1, CASE WHEN np = 1 THEN j[1] ELSE s[2] END]])
          END])])
    END) END)
LET part2 = p2[2]
RETURN part1, part2;
