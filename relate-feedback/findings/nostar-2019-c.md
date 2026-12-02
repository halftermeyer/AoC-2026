# 2019 Intcode days 13-25 (new solutions, answers submitted from Relate)

| day | example | native p1/p2 | wasm p1/p2 | time native / wasm | submissions | approach (one line) |
|-----|---------|--------------|------------|--------------------|-------------|---------------------|
| 13 | ok (made-up program: 2 / 1001) | ok / ok | ok / ok | 23.9 / 30.2 s | p1 1 right, p2 1 right | part 2 = reduce over game ticks, joystick = sign(ball - paddle), ~620k Intcode steps |
| 15 | ok (made-up maze program on the part 2 map: 3 / 4) | ok / ok | ok / ok | 2.0 / 2.5 s | p1 1 right, p2 1 right | DFS with backtracking stack in a reduce over moves, then one BFS from the oxygen system gives both answers |
| 17 | ok (made-up program printing the page map: 76 / 2351) | ok / ok | ok / ok | 12.2 / 15.1 s | p1 1 right, p2 1 right | scaffold walk to 'L,10' tokens; A/B/C found by UNWINDing prefix lengths + greedy tiling check |
| 19 | ok (made-up beam program: 500 / 3960396) | ok / ok | ok / ok | 21.3 / 25.9 s | p1 1 right, p2 1 right | one fresh machine per probe; 2,500 probes as rows; part 2 follows the left edge from y = 100 |
| 21 | ok (made-up program summing the script codes: 2901 / 4550) | ok / ok | ok / ok | 24.3 / 28.1 s | p1 1 right, p2 1 right | well-known springscripts (!A or !B or !C) and D, plus (E or H) for RUN |
| 23 | ok (made-up chain 0 -> 49 -> NAT: 49 / 60) | ok / ok | ok / ok | 8.2 / 10.5 s | p1 1 right, p2 1 right | 50 machines in synchronous rounds (one list comprehension per round), NAT on idle rounds |
| 25 | none (no example program; see header) | ok / - | ok / - | 63.4 / 76.5 s | p1 1 right (p2 never submitted) | DFS exploration taking safe items, walk to checkpoint, Gray-code subsets pruned by heavier/lighter |

No wrong submissions. Every answer was cross-checked with an independent Python Intcode before submitting.
Nothing left in not-in-app. All seven days have no example on the puzzle page; the example files (days 13-23) are
tiny MADE-UP Intcode programs written for this, described in each header.

## Notes (not Relate bugs)

- Same interpreter text as days 5-11 (copied verbatim from day 11 into each file), run as an outer x inner
  `reduce` skipping once `st <> 0`; let-bindings as `reduce(r = null, x IN [v] | ...)` (nostar-2019-a finding).
  Cost per Intcode step grows with the memory size (the state map is copied each step, item 3.1): ~19 us at
  1,076 cells (day 9), ~37 us at 2,050-2,650 cells (days 13, 21), ~50 us at 4,814 cells (day 25).
- Day 25 run time: plain Gray-code order needs 153 floor attempts on this input (~2.3M steps, ~115 s estimated);
  pruning with the floor's heavier/lighter answer cut it to 52 attempts (~1.1M steps, 63 s native).
- No `chr` / `ord`: ASCII <-> code through `split(' !"#...~', '')` + `coll.indexOf` and list indexing (days 17, 21, 25).
  Careful: `asc[c - 32]` with a control code below 10 would silently wrap to the end of the list (negative index).
- Without bitwise operators the day 25 subsets are 0/1 lists; Gray code bit i = `(g / 2^i + g / 2^(i+1)) % 2`.
- Day 25 uses a hard-coded list of the five well-known dangerous items (said in the header).
- Day 23 uses synchronous rounds (every machine runs once per round on the packets of the previous round): one
  rebuild of the 50-machine list per round instead of one per machine; it gives the same answers as the usual
  sequential round-robin (checked in Python).

## NEW Relate issues

None. Nothing in these seven days hit a limit or behaviour not already reported (no evaluation budget: plain
`reduce` iterations are not counted; peak RSS stayed under 200 MB; both engines agreed everywhere).
