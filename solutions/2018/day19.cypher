// Advent of Code 2018 - Day 19: Go With The Flow
// https://adventofcode.com/2018/day/19
// CS: register-machine emulation + reverse engineering | Graph: none
// The device runs in a reduce (state = [ip, status, previous ip, r0..r5]). A program that halts gives r0 directly
// (the example). The puzzle program first sets up a number n, then jumps back to instruction 1 to run a double loop
// that adds up the divisors of n (O(n^2) instructions, about 10^14 for part 2): the emulation stops when the
// instruction pointer comes back to 1 from anywhere but 0, takes n = the largest register, and sums its divisors.
// Ops: addr addi mulr muli banr bani borr bori setr seti gtir gtri gtrr eqir eqri eqrr (AND / OR bit by bit).

CYPHER 25
LET pw = [i IN range(0, 40) | toInteger(2 ^ i)]
LET lines = [l IN split(trim($data), '\n') WHERE trim(l) <> '']
LET ipr = toInteger(split(trim(lines[0]), ' ')[1])
LET prog = [l IN lines[1..] | head([p IN [split(trim(l), ' ')] | [p[0], toInteger(p[1]), toInteger(p[2]), toInteger(p[3])]])]
UNWIND [0, 1] AS r0
LET final = reduce(s = [0, 0, -1, r0, 0, 0, 0, 0, 0], step IN range(1, 100000) |
  CASE
    WHEN s[1] <> 0 THEN s
    WHEN s[0] < 0 OR s[0] >= size(prog) THEN [s[0], 1] + s[2..]
    WHEN s[0] = 1 AND s[2] <> 0 AND s[2] <> -1 THEN [s[0], 2] + s[2..]
    ELSE head([r IN [[i IN range(0, 5) | CASE i WHEN ipr THEN s[0] ELSE s[3 + i] END]] |
      head([ins IN [prog[s[0]]] |
        head([v IN [CASE ins[0]
            WHEN 'addr' THEN r[ins[1]] + r[ins[2]]
            WHEN 'addi' THEN r[ins[1]] + ins[2]
            WHEN 'mulr' THEN r[ins[1]] * r[ins[2]]
            WHEN 'muli' THEN r[ins[1]] * ins[2]
            WHEN 'banr' THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[ins[1]] / p) % 2 = 1 AND (r[ins[2]] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 'bani' THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[ins[1]] / p) % 2 = 1 AND (ins[2] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 'borr' THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[ins[1]] / p) % 2 = 1 OR (r[ins[2]] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 'bori' THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[ins[1]] / p) % 2 = 1 OR (ins[2] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 'setr' THEN r[ins[1]]
            WHEN 'seti' THEN ins[1]
            WHEN 'gtir' THEN CASE WHEN ins[1] > r[ins[2]] THEN 1 ELSE 0 END
            WHEN 'gtri' THEN CASE WHEN r[ins[1]] > ins[2] THEN 1 ELSE 0 END
            WHEN 'gtrr' THEN CASE WHEN r[ins[1]] > r[ins[2]] THEN 1 ELSE 0 END
            WHEN 'eqir' THEN CASE WHEN ins[1] = r[ins[2]] THEN 1 ELSE 0 END
            WHEN 'eqri' THEN CASE WHEN r[ins[1]] = ins[2] THEN 1 ELSE 0 END
            WHEN 'eqrr' THEN CASE WHEN r[ins[1]] = r[ins[2]] THEN 1 ELSE 0 END
          END] |
          head([r2 IN [[i IN range(0, 5) | CASE i WHEN ins[3] THEN v ELSE r[i] END]] |
            [r2[ipr] + 1, 0, s[0]] + r2])])])])
  END)
LET n = coll.max(final[3..])
LET answer = CASE final[1]
  WHEN 1 THEN final[3]
  ELSE reduce(t = 0, d IN range(1, toInteger(sqrt(n)) + 1) |
    t + CASE WHEN d * d <= n AND n % d = 0 THEN d + CASE WHEN d * d = n THEN 0 ELSE n / d END ELSE 0 END)
END
WITH r0, answer ORDER BY r0
WITH collect(answer) AS a
RETURN a[0] AS part1, a[1] AS part2;
