// Advent of Code 2020 - Day 8: Handheld Halting
// https://adventofcode.com/2020/day/8
// $data = puzzle input. Statements end with ';' at end of line.

CYPHER 25
LET prog = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [split(trim(l), ' ')[0], toInteger(split(trim(l), ' ')[1])]]
LET n = size(prog)
// part 1: run until an instruction is about to run a second time; state [pc, acc, stopped]
LET p1 = reduce(s = {pc: 0, acc: 0, seen: [], stop: false}, step IN range(1, n + 1) |
  CASE WHEN s.stop OR s.pc IN s.seen OR s.pc >= n THEN {pc: s.pc, acc: s.acc, seen: s.seen, stop: true}
  ELSE {pc: s.pc + CASE prog[s.pc][0] WHEN 'jmp' THEN prog[s.pc][1] ELSE 1 END,
        acc: s.acc + CASE prog[s.pc][0] WHEN 'acc' THEN prog[s.pc][1] ELSE 0 END,
        seen: s.seen + s.pc, stop: false}
  END)
// part 2: flip one jmp/nop. A program that ends does so within n steps (no instruction twice),
// so run each candidate n steps without bookkeeping and keep the one whose pc reached n.
LET runs = [k IN [i IN range(0, n - 1) WHERE prog[i][0] <> 'acc'] |
  reduce(s = [0, 0], step IN range(1, n) |
    CASE WHEN s[0] < 0 OR s[0] >= n THEN s
    ELSE [s[0] + CASE CASE WHEN s[0] = k THEN CASE prog[s[0]][0] WHEN 'jmp' THEN 'nop' ELSE 'jmp' END
                           ELSE prog[s[0]][0] END
                   WHEN 'jmp' THEN prog[s[0]][1] ELSE 1 END,
          s[1] + CASE prog[s[0]][0] WHEN 'acc' THEN prog[s[0]][1] ELSE 0 END]
    END)]
RETURN p1.acc AS part1,
       head([r IN runs WHERE r[0] = n | r[1]]) AS part2;
