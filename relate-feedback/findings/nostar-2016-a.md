# New solutions: 2016 days 7, 8, 10, 11, 13, 15, 16 (pure CYPHER 25, Relate 1.5.0, answers submitted here)

All runs through `watch.sh 1500 300`, one at a time; times are the whole file on the real input.
Every answer was run on both engines (same value) before it was sent with `tools/submit.py`.

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions (answer: result) | approach (one line) |
|---|---|---|---|---|---|---|
| 7 | ok (2; ex. 2: 3) | ok / ok | ok / ok | 0.28 s / 0.52 s | p1 110: right; p2 242: right | split on `[` then `]` into supernet / hypernet lists; ABBA by substring scan; p2 each ABA turned into its BAB and tested with CONTAINS |
| 8 | ok (6) | ok / ok | ok / ok | 0.02 s / 0.04 s | p1 116: right; p2 UPOJFLBCEZ: right | screen = list of rows of 0/1 folded by reduce; p2 reads the letters with a 4x6 AoC font table |
| 10 | ok (2; outputs 5, 2, 3) | ok / ok | ok / ok | 0.15 s / 0.25 s | p1 86: right; p2 22847: right | fixed point on per-bot chip lists: chips = inputs + low/high of every giver holding two chips |
| 11 | ok (11; p2 unreachable: -1) | ok / ok | ok / ok | 7.7 s / 12.2 s | p1 31: right; p2 55: right | BFS on canonical states (sorted (gen, chip) floor pairs packed in one int); layer dedup against the 2 previous layers with coll.distinct |
| 13 | ok (11) | ok / ok | ok / ok | 0.82 s / 1.52 s | p1 90: right; p2 135: right | maze on an 80x80 window (popcount by powers of two); BFS = one sweep of a distance list per layer |
| 15 | ok (5) | ok / ok | ok / ok | <0.01 s / 0.03 s | p1 148737: right; p2 2353212: right | Chinese remainder by sieving (fold the discs keeping t and the step) |
| 16 | ok (01100) | ok / ok | ok / ok | <0.01 s / 0.01 s | p1 10010100110011100: right; p2 01100100101101100: right | no string: checksum char = parity of 1s in a block of 2^k chars; prefix count of 1s in closed form (a/b blocks + paper-folding separators) |

No new Relate issues found on these days. Everything used (nested list comprehensions with `head([x IN [..] | ..])`
as local bindings, reduce over list-of-lists state, `coll.distinct` / `coll.flatten` / `coll.sort` / `coll.min` /
`coll.max`, `toInteger(2 ^ k)`, negative `%` normalised with `((x % n) + n) % n`) behaved as in Neo4j on both
engines. Known limits designed around: no bitwise operators (day 13 popcount via `(v / 2^k) % 2`, day 16 parity
via counts), AND not short-circuiting (day 13 neighbour tests `c % n > 0 AND d[c - 1] = ...` only ever read a
valid index or a harmless wrap-around, never an error), list updates copying (day 11 keeps frontiers as plain int
lists; day 13 rebuilds a 6,400-element distance list per BFS layer, ~100 layers, under 100 MB).

Note (not a Relate issue): day 11 part 2 with 7 pairs explores its BFS in 7.7 s native / 12 s WASM thanks to the
pair canonicalisation; deduplicating each new layer against only the two previous ones (moves are reversible) avoids
a global visited set, and `coll.distinct(prev + cur + next)[size(prev) + size(cur)..]` does the set difference in
one native call instead of `NOT x IN list` per element.
