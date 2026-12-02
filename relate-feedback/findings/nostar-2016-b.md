# New 2016 solutions without accepted answers (agent b): days 18-24

All runs through `watch.sh 1500 300`, one at a time. Times are the whole file (native from aoc.py, WASM from
tools/wasm_run.mjs). Answers submitted with tools/submit.py after the example passed on both engines and the real
input gave the same value on both.

STATUS_TABLE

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
