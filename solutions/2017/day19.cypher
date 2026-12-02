// Advent of Code 2017 - Day 19: A Series of Tubes
// https://adventofcode.com/2017/day/19
// CS: Path following on a character grid | Graph: none
// State {r, c, d (0 down, 1 left, 2 up, 3 right), seen, steps}; at a '+' the packet turns to the perpendicular
// direction whose neighbour is not blank. Steps run as an outer x inner reduce that skips once off the line.

CYPHER 25
LET g = [l IN split($data, '\n') WHERE trim(l) <> '']
LET h = size(g)
LET dr = [1, 0, -1, 0]
LET dc = [0, -1, 0, 1]
LET start = {r: 0, c: size(split(g[0], '|')[0]), d: 0, seen: '', steps: 0, done: false}
LET run = reduce(s0 = start, _o IN range(1, 400) |
  CASE WHEN s0.done THEN s0 ELSE
  reduce(s = s0, _ IN range(1, 400) |
    CASE WHEN s.done THEN s ELSE
    head([here IN [substring(g[s.r], s.c, 1)] |
      head([nd IN [CASE WHEN here <> '+' THEN s.d ELSE
          head([d IN [(s.d + 1) % 4, (s.d + 3) % 4]
                WHERE 0 <= s.r + dr[d] < h AND s.c + dc[d] >= 0
                  AND coalesce(substring(g[CASE WHEN 0 <= s.r + dr[d] < h THEN s.r + dr[d] ELSE 0 END],
                                         CASE WHEN s.c + dc[d] >= 0 THEN s.c + dc[d] ELSE 0 END, 1), '') <> ' '
                  AND substring(g[CASE WHEN 0 <= s.r + dr[d] < h THEN s.r + dr[d] ELSE 0 END],
                                CASE WHEN s.c + dc[d] >= 0 THEN s.c + dc[d] ELSE 0 END, 1) <> '']) END] |
        head([nxt IN [[s.r + dr[nd], s.c + dc[nd]]] |
          head([nch IN [CASE WHEN 0 <= nxt[0] < h AND nxt[1] >= 0
                          THEN substring(g[CASE WHEN 0 <= nxt[0] < h THEN nxt[0] ELSE 0 END],
                                         CASE WHEN nxt[1] >= 0 THEN nxt[1] ELSE 0 END, 1) ELSE '' END] |
            {r: nxt[0], c: nxt[1], d: nd, steps: s.steps + 1, done: nch = ' ' OR nch = '',
             seen: s.seen + CASE WHEN 'A' <= here <= 'Z' THEN here ELSE '' END}])])])]) END) END)
LET part1 = run.seen
LET part2 = run.steps
RETURN part1, part2;
