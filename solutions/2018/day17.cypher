// Advent of Code 2018 - Day 17: Reservoir Research
// https://adventofcode.com/2018/day/17
// CS: flood fill with an explicit stack of water sources | Graph: none
// The ground is kept twice, as row strings and as column strings (strings are cheap to carry in a reduce state;
// lists of numbers are copied at every step). A source [x, y, sig] on the stack falls down its column to the first
// clay or still water (the first character found with split()), or stops on flowing water ('|') on its first visit
// (another stream already handles it), or leaves the map. On landing it spreads on that row both ways while the
// cell below is clay / still water and no clay is next: closed on both sides, the row turns to still water ('~')
// and the source is processed again (one row higher); open on a side, the row turns to '|' and each open edge is
// pushed as a new source. A source whose spread gives the same result as last time is done (popped).
// Part 1: '|' and '~' cells between the lowest and highest clay rows; part 2: '~' cells.

CYPHER 25
LET segs = [l IN split(trim($data), '\n') WHERE trim(l) <> '' |
  head([p IN [split(replace(replace(replace(l, ' ', ''), 'x=', ''), 'y=', ''), ',')] |
    head([r IN [split(p[1], '..')] |
      CASE WHEN l STARTS WITH 'x'
        THEN {x1: toInteger(p[0]), x2: toInteger(p[0]), y1: toInteger(r[0]), y2: toInteger(r[1])}
        ELSE {y1: toInteger(p[0]), y2: toInteger(p[0]), x1: toInteger(r[0]), x2: toInteger(r[1])} END])])]
LET minX = coll.min([s IN segs | s.x1]) - 1
LET w = coll.max([s IN segs | s.x2]) - minX + 2
LET minY = coll.min([s IN segs | s.y1])
LET maxY = coll.max([s IN segs | s.y2])
LET h = maxY + 1
LET rows0 = [y IN range(0, maxY) | head([ss IN [[s IN segs WHERE s.y1 <= y <= s.y2]] |
  reduce(t = '', x IN range(0, w - 1) |
    t + CASE WHEN any(s IN ss WHERE s.x1 <= x + minX <= s.x2) THEN '#' ELSE '.' END)])]
LET cols0 = [x IN range(0, w - 1) | head([ss IN [[s IN segs WHERE s.x1 <= x + minX <= s.x2]] |
  reduce(t = '', y IN range(0, maxY) |
    t + CASE WHEN any(s IN ss WHERE s.y1 <= y <= s.y2) THEN '#' ELSE '.' END)])]
LET pipes = reduce(t = '', y IN range(0, maxY) | t + '|')
LET tildes = reduce(t = '', x IN range(0, w - 1) | t + '~')
LET res = reduce(st = [rows0, cols0, [[500 - minX, 0, []]]], step IN range(1, 1000000) |
  CASE WHEN size(st[2]) = 0 THEN st ELSE
    head([top IN [st[2][-1]] | head([x IN [top[0]] | head([y IN [top[1]] |
    CASE WHEN substring(st[0][y], x, 1) = '~' THEN [st[0], st[1], st[2][..-1]] ELSE
      head([rest IN [substring(st[1][x], y + 1)] |
        head([yb IN [y + 1 + coll.min([c IN CASE WHEN size(top[2]) = 0 THEN ['#', '~', '|'] ELSE ['#', '~'] END |
                                       size(split(rest, c)[0])])] |
          // yl: last row of the fall; stop: the fall ends on flowing water or off the map (no spread)
          head([stop IN [yb > maxY OR substring(st[1][x], yb, 1) = '|'] |
            head([yl IN [CASE WHEN yb > maxY THEN maxY ELSE yb - 1 END] |
              // mark the column y..yl as flowing water
              head([rows IN [[i IN range(0, maxY) | CASE WHEN y <= i <= yl
                                THEN left(st[0][i], x) + '|' + substring(st[0][i], x + 1) ELSE st[0][i] END]] |
                head([cols IN [[k IN range(0, w - 1) | CASE WHEN k = x
                                THEN left(st[1][k], y) + left(pipes, yl - y + 1) + substring(st[1][k], yl + 1) ELSE st[1][k] END]] |
                  CASE WHEN stop THEN [rows, cols, st[2][..-1]] ELSE
                    head([rc IN [split(rows[yl], '')] | head([bc IN [split(rows[yl + 1], '')] |
                      head([l IN [head([k IN range(x, 0, -1) WHERE NOT bc[k] IN ['#', '~'] OR rc[k - 1] = '#'])] |
                        head([r IN [head([k IN range(x, w - 1) WHERE NOT bc[k] IN ['#', '~'] OR rc[k + 1] = '#'])] |
                          head([closed IN [bc[l] IN ['#', '~'] AND bc[r] IN ['#', '~']] |
                            head([ch IN [CASE WHEN closed THEN '~' ELSE '|' END] |
                              head([rows2 IN [[i IN range(0, maxY) | CASE WHEN i = yl
                                  THEN left(rows[i], l) + left(CASE WHEN closed THEN tildes ELSE pipes END, r - l + 1) + substring(rows[i], r + 1)
                                  ELSE rows[i] END]] |
                                head([cols2 IN [[k IN range(0, w - 1) | CASE WHEN l <= k <= r
                                    THEN left(cols[k], yl) + ch + substring(cols[k], yl + 1) ELSE cols[k] END]] |
                                  CASE
                                    WHEN closed THEN [rows2, cols2, st[2][..-1] + [[x, y, [-1]]]]
                                    WHEN top[2] = [l, r, yl] THEN [rows2, cols2, st[2][..-1]]
                                    ELSE [rows2, cols2, st[2][..-1] + [[x, y, [l, r, yl]]] +
                                          CASE WHEN bc[l] IN ['#', '~'] THEN [] ELSE [[l, yl, []]] END +
                                          CASE WHEN bc[r] IN ['#', '~'] THEN [] ELSE [[r, yl, []]] END]
                                  END])])])])])])])])
                  END])])])])])])
    END])])])
  END)
LET counted = res[0][minY..]
RETURN reduce(t = 0, r IN counted | t + size(r) - size(replace(replace(r, '|', ''), '~', ''))) AS part1,
       reduce(t = 0, r IN counted | t + size(r) - size(replace(r, '~', ''))) AS part2;
