// Advent of Code 2018 - Day 16: Chronal Classification
// https://adventofcode.com/2018/day/16
// Ops are numbered 0..15: addr addi mulr muli banr bani borr bori setr seti gtir gtri gtrr eqir eqri eqrr.
// No bitwise operators in Cypher: AND / OR are done bit by bit over 32 powers of two.
// Part 2: candidates of each opcode = ops that fit all its samples; an opcode with one candidate left fixes that op,
// which is removed from the others (16 rounds), then the program runs in a reduce over the 4 registers.
// The example has samples only (part 2 is null on it).

CYPHER 25
LET pw = [i IN range(0, 31) | toInteger(2 ^ i)]
LET parts = split(trim($data), '\n\n\n')
LET samples = [blk IN split(parts[0], '\n\n') WHERE trim(blk) <> '' |
  head([ls IN [[l IN split(trim(blk), '\n') |
    [x IN split(trim(replace(replace(replace(replace(replace(l, 'Before:', ''), 'After:', ''), '[', ''), ']', ''), ',', ' ')), ' ')
     WHERE x <> '' | toInteger(x)]]] |
    {before: ls[0], ins: ls[1], after: ls[2]}])]
LET program = CASE WHEN size(parts) > 1
  THEN [l IN split(trim(parts[1]), '\n') WHERE trim(l) <> '' | [x IN split(trim(l), ' ') | toInteger(x)]] END
// matches: which of the 16 ops turn `before` into `after` for this sample
LET checked = [s IN samples |
  head([abc IN [[s.ins[1], s.ins[2], s.ins[3]]] |
    head([r IN [s.before] |
      {code: s.ins[0], matches: [o IN range(0, 15) WHERE
        [i IN range(0, 3) | CASE i WHEN abc[2] THEN
          CASE o
            WHEN 0 THEN r[abc[0]] + r[abc[1]]
            WHEN 1 THEN r[abc[0]] + abc[1]
            WHEN 2 THEN r[abc[0]] * r[abc[1]]
            WHEN 3 THEN r[abc[0]] * abc[1]
            WHEN 4 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 AND (r[abc[1]] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 5 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 AND (abc[1] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 6 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 OR (r[abc[1]] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 7 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 OR (abc[1] / p) % 2 = 1 THEN p ELSE 0 END)
            WHEN 8 THEN r[abc[0]]
            WHEN 9 THEN abc[0]
            WHEN 10 THEN CASE WHEN abc[0] > r[abc[1]] THEN 1 ELSE 0 END
            WHEN 11 THEN CASE WHEN r[abc[0]] > abc[1] THEN 1 ELSE 0 END
            WHEN 12 THEN CASE WHEN r[abc[0]] > r[abc[1]] THEN 1 ELSE 0 END
            WHEN 13 THEN CASE WHEN abc[0] = r[abc[1]] THEN 1 ELSE 0 END
            WHEN 14 THEN CASE WHEN r[abc[0]] = abc[1] THEN 1 ELSE 0 END
            ELSE CASE WHEN r[abc[0]] = r[abc[1]] THEN 1 ELSE 0 END
          END ELSE r[i] END] = s.after]}])])]
LET part1 = size([s IN checked WHERE size(s.matches) >= 3])
LET cand0 = [code IN range(0, 15) | [o IN range(0, 15) WHERE all(s IN checked WHERE s.code <> code OR o IN s.matches)]]
LET opOf = reduce(st = {cand: cand0, op: [c IN range(0, 15) | -1]}, round IN range(1, 16) |
  head([code IN [head([c IN range(0, 15) WHERE st.op[c] = -1 AND size(st.cand[c]) = 1])] |
    CASE WHEN code IS NULL THEN st ELSE
      head([o IN [st.cand[code][0]] |
        {cand: [cs IN st.cand | [x IN cs WHERE x <> o]],
         op: [c IN range(0, 15) | CASE c WHEN code THEN o ELSE st.op[c] END]}])
    END])).op
LET regs = reduce(r = [0, 0, 0, 0], ins IN coalesce(program, []) |
  head([o IN [opOf[ins[0]]] |
    head([abc IN [[ins[1], ins[2], ins[3]]] |
      [i IN range(0, 3) | CASE i WHEN abc[2] THEN
        CASE o
          WHEN 0 THEN r[abc[0]] + r[abc[1]]
          WHEN 1 THEN r[abc[0]] + abc[1]
          WHEN 2 THEN r[abc[0]] * r[abc[1]]
          WHEN 3 THEN r[abc[0]] * abc[1]
          WHEN 4 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 AND (r[abc[1]] / p) % 2 = 1 THEN p ELSE 0 END)
          WHEN 5 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 AND (abc[1] / p) % 2 = 1 THEN p ELSE 0 END)
          WHEN 6 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 OR (r[abc[1]] / p) % 2 = 1 THEN p ELSE 0 END)
          WHEN 7 THEN reduce(t = 0, p IN pw | t + CASE WHEN (r[abc[0]] / p) % 2 = 1 OR (abc[1] / p) % 2 = 1 THEN p ELSE 0 END)
          WHEN 8 THEN r[abc[0]]
          WHEN 9 THEN abc[0]
          WHEN 10 THEN CASE WHEN abc[0] > r[abc[1]] THEN 1 ELSE 0 END
          WHEN 11 THEN CASE WHEN r[abc[0]] > abc[1] THEN 1 ELSE 0 END
          WHEN 12 THEN CASE WHEN r[abc[0]] > r[abc[1]] THEN 1 ELSE 0 END
          WHEN 13 THEN CASE WHEN abc[0] = r[abc[1]] THEN 1 ELSE 0 END
          WHEN 14 THEN CASE WHEN r[abc[0]] = abc[1] THEN 1 ELSE 0 END
          ELSE CASE WHEN r[abc[0]] = r[abc[1]] THEN 1 ELSE 0 END
        END ELSE r[i] END]])]))
RETURN part1, CASE WHEN program IS NULL THEN null ELSE regs[0] END AS part2;
