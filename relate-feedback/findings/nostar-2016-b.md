# New 2016 solutions without accepted answers (agent b): days 18-24

All runs through `watch.sh 1500 300`, one at a time. Times are the whole file (native from aoc.py, WASM from
tools/wasm_run.mjs). Answers submitted with tools/submit.py after the example passed on both engines and the real
input gave the same value on both.

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions (answer, result) | approach (one line) |
|---|---|---|---|---|---|---|
| 18 | ok (38; p2 has none, same code) | ok / ok | ok / ok | 24 s / 30 s | p1 1978 right; p2 20003246 right | trap = left XOR right; row as padded 0/1 list, one comprehension per row, 400k-step reduce |
| 19 | ok (3 / 2) | ok / ok | ok / ok | <0.01 s / 0.03 s | p1 1830117 right; p2 1417887 right | closed forms: Josephus k=2 (power of 2), across-circle variant (power of 3) |
| 20 | ok (3 / 2, max IP 9) | ok / ok | ok / ok | <0.01 s / 0.02 s | p1 23923783 right; p2 125 right | ranges sorted, one sweep keeping the lowest uncovered IP and summing the gaps |
| 21 | ok (decab; p2 self-check decab -> abcde) | ok / ok | ok / ok | <0.01 s / 0.01 s | p1 dbfgaehc right; p2 aghfcdeb right | letters list folded by reduce; p2 inverse ops in reverse order ("rotate based" inverted by trying the n left rotations) |
| 22 | p1 none on page; p2 ok (7) | ok / ok | ok / ok | 0.7 s / 1.0 s | p1 985 right; p2 179 right | p1 comprehension over all pairs; p2 hole BFS (frontier lists) to the goal's left + 1 + 5 per column, top-rows assumption checked |
| 23 | ok (3) | ok / ok | ok / ok | <0.01 s / 0.02 s | p1 14445 right; p2 479011005 right | day 12 interpreter + tgl, op codes in the state, add- and multiply-loop peepholes |
| 24 | ok (14; p2 20, page gives none) | ok / ok | ok / ok | 0.2 s / 0.4 s | p1 498 right; p2 804 right | BFS from each point (frontier lists), 7! permutations by reduce + coll.flatten; p2 adds the way back |

14 submissions, all right first time (no wrong answer). All seven days are in `solutions/2016/` (examples in
`solutions/2016/examples/`); nothing in not-in-app. Peak RSS native 40-80 MB, WASM <= 103 MB (day 18).

## New Relate findings

None. Every day ran first time on both engines with the known limits designed around up front (no AND/OR
guards protecting the right side, compact list state, bounded reduce loops instead of the 1/0 loop).

## Notes (no finding)
- Day 18 part 2 (400,000 rows of 100 tiles): a plain `reduce` over `range(1, 400000)` whose state is a map holding
  a 102-element 0/1 list, rebuilt by one comprehension per step: 24 s native, 30 s WASM, ~80-100 MB peak. About
  0.6 us per tile update. No chunking needed (range of 400k is far below the range() limit).
- Day 23: the tgl-modified program is kept as a list of small op codes in the reduce state (arguments parsed once
  outside), and two peepholes (add loop, multiply loop) are matched on the current op codes, so part 2 (a = 12,
  ~480M naive steps) finishes in a few hundred steps. List indexing past the end returns null, so a padded op list
  is enough to make the window guards safe even though AND does not short-circuit.
- Day 24 and day 22: grid BFS with frontier lists only (next = neighbours(front) - front - previous front, valid on
  an undirected graph), no visited list to copy: 0.2-0.8 s.
- Day 22 part 2 uses the usual layout reasoning (hole BFS to the goal's left neighbour, then 5 moves per column);
  the query checks the assumption (top two rows wall-free) and returns null otherwise.
