// Advent of Code 2018 - Day 14: Chocolate Charts
// https://adventofcode.com/2018/day/14
// CS: sequential generation with a chunked scoreboard | Graph: none
// About 20M recipes for part 2, one at a time. Relate limits that shape the code: substring() costs O(offset)
// (strings are scanned), and a list carried in a reduce state is copied at every step, while a string is not.
// So the scoreboard is a list of finished 1000-character strings (chunks) plus a short tail string. An outer reduce
// runs generations; each generation binds the chunk list once and runs 2000 steps of an inner reduce whose state
// is only [tail, elf 1, elf 2]; then the tail is cut into new chunks. A digit at p is read from chunk p / 1000 or
// from the tail. After each generation the new digits (plus the 5 before) are searched for the part 2 pattern;
// split(w, pattern)[0] gives the offset of the first match.

CYPHER 25
LET n = toInteger(trim($data))
LET pat = trim($data)
LET cs = 1000
// state: [chunks, tail, elf1, elf2, part 2 index or -1]
LET res = reduce(o = [[], '37', 0, 1, -1], g IN range(1, 100000) |
  CASE WHEN o[4] >= 0 AND size(o[0]) * cs + size(o[1]) >= n + 10 THEN o ELSE
    head([ch IN [o[0]] | head([nb IN [size(ch) * cs] |
      head([t IN [reduce(t = [o[1], o[2], o[3]], i IN range(1, 2000) |
        head([da IN [toInteger(CASE WHEN t[1] < nb THEN substring(ch[t[1] / cs], t[1] % cs, 1)
                                    ELSE substring(t[0], t[1] - nb, 1) END)] |
          head([db IN [toInteger(CASE WHEN t[2] < nb THEN substring(ch[t[2] / cs], t[2] % cs, 1)
                                      ELSE substring(t[0], t[2] - nb, 1) END)] |
            head([ns IN [t[0] + toString(da + db)] |
              [ns, (t[1] + 1 + da) % (nb + size(ns)), (t[2] + 1 + db) % (nb + size(ns))]])])]))] |
        head([k IN [size(t[0]) / cs] |
          head([w IN [CASE WHEN o[4] >= 0 THEN '' ELSE
                        CASE WHEN size(ch) > 0 THEN right(ch[-1], 5) ELSE '' END + t[0] END] |
            [ch + [i IN range(0, k - 1) | substring(t[0], i * cs, cs)],
             substring(t[0], k * cs),
             t[1], t[2],
             CASE WHEN o[4] >= 0 THEN o[4]
                  WHEN w CONTAINS pat THEN nb - CASE WHEN size(ch) > 0 THEN 5 ELSE 0 END + size(split(w, pat)[0])
                  ELSE -1 END]])])])])])
  END)
LET board = res[0]
LET nb = size(board) * cs
RETURN reduce(s = '', p IN range(n, n + 9) |
         s + CASE WHEN p < nb THEN substring(board[p / cs], p % cs, 1) ELSE substring(res[1], p - nb, 1) END) AS part1,
       res[4] AS part2;
