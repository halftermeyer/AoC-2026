// Advent of Code 2023 - Day 20: Pulse Propagation
// https://adventofcode.com/2023/day/20
// No graph. Modules are indexed; each one's state is an integer: the on/off bit of a flip-flop, or the bitmask of
// the last pulse remembered from each input of a conjunction (bits set with arithmetic: no bitwise operators).
// A press is a reduce over pulse generations, each generation a sequential reduce over its pulses
// [destination, input bit weight, value, source], so pulses are handled in the puzzle's FIFO order.
// Part 1: low * high pulses counted over the first 1000 presses. Part 2: rx is fed by one conjunction (the hub);
// the press at which each hub input first sends it a high pulse is its period, and the answer is their LCM.

CYPHER 25
LET lines = split($data, '\n')
LET defs = [l IN lines | [substring(l, 0, 1), replace(replace(split(l, ' -> ')[0], '%', ''), '&', ''), split(split(l, ' -> ')[1], ', ')]]
LET names = coll.distinct([d IN defs | d[1]] + coll.flatten([d IN defs | d[2]]))
LET n = size(names)
LET types = [nm IN names | coalesce([d IN defs WHERE d[1] = nm | d[0]][0], '')]
LET dnames = [nm IN names | coalesce([d IN defs WHERE d[1] = nm | d[2]][0], [])]
LET srcs = [d IN range(0, n - 1) | [i IN range(0, n - 1) WHERE names[d] IN dnames[i]]]
LET full = [d IN range(0, n - 1) | toInteger(2 ^ size(srcs[d])) - 1]
// dests[i] = [[d, weight of i's bit in d's memory]]
LET dests = [i IN range(0, n - 1) |
  [dn IN dnames[i] | [coll.indexOf(names, dn), toInteger(2 ^ coll.indexOf(srcs[coll.indexOf(names, dn)], i))]]]
LET bc = coll.indexOf(names, 'broadcaster')
LET hub = coalesce([i IN range(0, n - 1) WHERE 'rx' IN dnames[i]][0], -1)
LET hubsrcs = CASE WHEN hub < 0 THEN [] ELSE srcs[hub] END
LET res = reduce(st = {s: [i IN range(0, n - 1) | 0], lo: 0, hi: 0, first: [x IN hubsrcs | 0]},
                 press IN range(1, 10000) |
  CASE WHEN press > 1000 AND all(f IN st.first WHERE f > 0) THEN st ELSE
  reduce(g = st {.*, q: [[bc, 1, 0, -1]], c: CASE WHEN press <= 1000 THEN 1 ELSE 0 END}, gen IN range(1, 200) |
    CASE WHEN size(g.q) = 0 THEN g ELSE
    reduce(h = g {.*, q: []}, p IN g.q |
      CASE
        WHEN types[p[0]] = 'b' THEN h {.*, lo: h.lo + h.c * (1 - p[2]), hi: h.hi + h.c * p[2],
                                       q: h.q + [d IN dests[p[0]] | [d[0], d[1], p[2], p[0]]]}
        WHEN types[p[0]] = '%' AND p[2] = 0 THEN h {.*, lo: h.lo + h.c,
                                       s: h.s[..p[0]] + [1 - h.s[p[0]]] + h.s[p[0] + 1..],
                                       q: h.q + [d IN dests[p[0]] | [d[0], d[1], 1 - h.s[p[0]], p[0]]]}
        WHEN types[p[0]] = '&' THEN h {.*, lo: h.lo + h.c * (1 - p[2]), hi: h.hi + h.c * p[2],
                                       s: h.s[..p[0]] + [h.s[p[0]] + (p[2] - h.s[p[0]] / p[1] % 2) * p[1]] + h.s[p[0] + 1..],
                                       first: CASE WHEN p[0] = hub AND p[2] = 1
                                                   THEN [k IN range(0, size(h.first) - 1) |
                                                          CASE WHEN hubsrcs[k] = p[3] AND h.first[k] = 0 THEN press ELSE h.first[k] END]
                                                   ELSE h.first END,
                                       q: h.q + [d IN dests[p[0]] |
                                         [d[0], d[1],
                                          CASE WHEN h.s[p[0]] + (p[2] - h.s[p[0]] / p[1] % 2) * p[1] = full[p[0]] THEN 0 ELSE 1 END,
                                          p[0]]]}
        ELSE h {.*, lo: h.lo + h.c * (1 - p[2]), hi: h.hi + h.c * p[2]} END) END) END)
RETURN res.lo * res.hi AS part1,
       CASE WHEN size(res.first) = 0 THEN null ELSE
         reduce(l = 1, f IN res.first |
           l / reduce(e = [l, f], i IN range(1, 100) | CASE WHEN e[1] = 0 THEN e ELSE [e[1], e[0] % e[1]] END)[0] * f) END AS part2;
