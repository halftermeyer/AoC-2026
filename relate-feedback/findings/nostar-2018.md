# New 2018 solutions without accepted answers (agent nostar-2018): days 9, 13, 14, 15, 17, 19, 21, 24

All runs through `watch.sh 1500 300`, one at a time. Times are the whole file on the real input (native from aoc.py,
WASM from tools/wasm_run.mjs). Every answer was submitted with tools/submit.py only after the example(s) passed on
both engines and the real input gave the same value on both; each was also cross-checked with a Python brute force.

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions (p1 / p2) | approach (one line) |
|---|---|---|---|---|---|---|
| 9 | 32 (+ 146373 ex. 2) both engines | ok / ok | ok / ok | 12.5 s / 20.3 s | 1 right / 1 right (one earlier call died on a DNS error before sending) | circle as a FIFO stream: 4 blocks simulated, then 37 items per 23 marbles as a formula of earlier positions, built in ~13 doubling generations of one list comprehension |
| 13 | 7,3 and 6,4 (ex. 2) both engines | ok / ok | ok / ok | 0.7 s / 1.2 s | 1 right / 1 right | reduce over ticks, inner reduce over carts sorted by y*1000+x |
| 14 | 5158916779 and 2018 (ex. 2) both engines | ok / ok | ok / ok | 84 s / 145 s | 1 right / 1 right | 20M recipes: chunked scoreboard (list of 1000-char strings + tail string), outer reduce of 2000-step generations; split() to find the pattern |
| 15 | 27730/4988 and 18740/1140 (ex. 2) both engines | ok / ok | ok / ok | 12.1 s / 24.8 s | 1 right / 1 right | map as one string, level BFS carrying the first step, visited cells marked in a string copy; part 2 linear power search, aborting on the first elf death |
| 17 | 57 / 29 both engines | ok / ok | ok / ok | 15.9 s / 25.8 s | 1 right / 1 right | explicit stack of water sources over row strings + column strings (fall = first `#`/`~` found with split) |
| 19 | 6 both engines (example halts) | ok / ok | ok / ok | 0.03 s / 0.08 s | 1 right / 1 right | elfcode VM in a reduce until the program re-enters its loop, then sum of divisors of the largest register |
| 21 | none on the page | ok / ok | ok / ok | 0.3 s / 0.5 s | 1 right / 1 right | program read as x -> f(x) (constants parsed from it, AND/OR by / and %), Floyd cycle detection in one reduce |
| 24 | 5216 / 51 both engines | ok / ok | ok / ok | 5.6 s / 9.3 s | 1 right / 1 right | nested reduces (selection, attack); stalemate = loss; boost by doubling then binary search |

Nothing left in not-in-app.

## New Relate findings

### `substring(s, i, 1)` costs O(i): strings are scanned from the start
- category: performance
- days: 2018 day 14 (20M-digit scoreboard), shaped days 15 and 17 as well
- repro (native):
  ```
  CYPHER 25 LET s = reduce(t = '', i IN range(1, 1000) | t + '0123456789') LET big = reduce(t = '', i IN range(1, 100) | t + s)
  RETURN reduce(c = 0, i IN range(1, 20000) | c + toInteger(substring(big, i % 10, 1))) AS near_start;          // 0.01 s
  CYPHER 25 LET s = reduce(t = '', i IN range(1, 1000) | t + '0123456789') LET big = reduce(t = '', i IN range(1, 100) | t + s)
  RETURN reduce(c = 0, i IN range(1, 20000) | c + toInteger(substring(big, 999990 + i % 10, 1))) AS near_end;  // 9.7 s
  CYPHER 25 LET big = [i IN range(0, 999999) | i % 10]
  RETURN reduce(c = 0, i IN range(1, 20000) | c + big[999990 + i % 10]) AS list_near_end;                       // 0.14 s
  ```
- observed: ~0.5 ms per character read at offset 1M (about 0.5 ns per character skipped), so one read is linear in the
  offset; a list element at the same index is O(1). Presumably char indexing over UTF-8.
- expected: O(1) for ASCII-only strings at least (Neo4j's Java strings index in O(1)). Strings are otherwise the
  cheapest big value in Relate (see next finding), so they are the natural board / grid representation.
- workaround: cut long strings into 1000-character chunks in a list (`chunks[p / 1000]`, then `substring` inside the
  chunk); for day 14 the first naive version (one growing string) would have needed hours.

### A list carried unchanged in a `reduce` state is deep-copied at every step, and native keeps every copy
- category: performance + memory (native); related to FEEDBACK 3.1 (appends), but here nothing is appended
- days: 2018 day 14 and 17 (designed around it), day 9
- repro:
  ```
  CYPHER 25 LET big2 = [i IN range(1, 100000) | i % 10]
  LET r = reduce(st = [big2, 0], i IN range(1, 10000) | [st[0], st[1] + 1]) RETURN r[1] AS c;            // 3.55 s
  CYPHER 25 LET big2 = [i IN range(1, 100000) | i % 10]
  LET r = reduce(st = {l: big2, c: 0}, i IN range(1, 10000) | {l: st.l, c: st.c + 1}) RETURN r.c AS c;  // 3.43 s
  CYPHER 25 LET big2 = reduce(s = '', i IN range(1, 10000) | s + '0123456789')
  LET r = reduce(st = [big2, 0], i IN range(1, 10000) | [st[0], st[1] + 1]) RETURN r[1] AS c;            // 0.03 s
  ```
  and the memory side:
  ```
  CYPHER 25 LET l = [i IN range(1, 1000000) | i % 10]
  RETURN reduce(st = [l, 0], i IN range(1, $n) | [st[0], st[1] + 1])[1] AS list_state;
  // native: n = 50 -> peak RSS 1.36 GB, n = 100 -> killed at 1.5 GB;  WASM: n = 50 -> 174 MB
  ```
- observed: putting a list into the new accumulator copies all its elements (0.35 ms per step for 100k integers), with
  a list or a map state alike, while a string of the same size is shared. On native, the copies are not released
  while the reduce runs (~27 MB kept per step for a 1M-integer list), so a modest loop runs out of memory; WASM
  frees them.
- expected: share immutable values (reference counting), as Relate already does for strings; at the very least free
  the previous accumulator. Carrying a lookup table next to a counter is the standard reduce state.
- workaround: keep big lists outside the state (a LET variable read inside the reduce costs nothing; 100k reads of
  a 1M-element outer list take 0.18 s), or keep the state as strings (days 14, 15, 17: lists of strings are cheap
  because each string is shared). Where a list must grow (day 9, 2M items), grow it in a few generations of one
  list comprehension each, not one item per step.

## Notes (no finding)
- Day 19 and 21 rely on reading the puzzle program (the usual approach for these two days): day 19 emulates the
  program only until it re-enters its main loop (the example, which halts, is fully emulated); day 21 parses the
  seed / multiplier / masks from the program. Bitwise AND / OR (FEEDBACK 6.1) are done with `/` and `%` (day 21) or
  bit by bit (day 19's generic VM).
- Runner inconsistency (not Relate): the second example is `aoc.py ... -e 2` but `wasm_run.mjs ... -e2`
  (`-e 2` in wasm_run silently runs example 1).
- Day 24's binary search assumes that winning is monotonic in the boost once stalemates count as losses; a Python
  scan of boosts 0..199 confirmed it for this input.
