// Advent of Code 2017 - Day 8: I Heard You Like Registers
// https://adventofcode.com/2017/day/8
// CS: Interpreter (registers in a list indexed by name position) | Graph: none

CYPHER 25
LET ins = [l IN split($data, '\n') WHERE size(trim(l)) > 0 |
  head([w IN [split(trim(l), ' ')] | {r: w[0], d: CASE w[1] WHEN 'inc' THEN 1 ELSE -1 END * toInteger(w[2]),
                                       c: w[4], op: w[5], v: toInteger(w[6])}])]
LET names = coll.distinct([i IN ins | i.r] + [i IN ins | i.c])
LET prog = [i IN ins | {r: coll.indexOf(names, i.r), d: i.d, c: coll.indexOf(names, i.c), op: i.op, v: i.v}]
LET final = reduce(s = {regs: [x IN names | 0], best: 0}, i IN prog |
  head([x IN [s.regs[i.c]] |
    CASE WHEN CASE i.op WHEN '>' THEN x > i.v WHEN '<' THEN x < i.v WHEN '>=' THEN x >= i.v
                         WHEN '<=' THEN x <= i.v WHEN '==' THEN x = i.v ELSE x <> i.v END
      THEN head([nv IN [s.regs[i.r] + i.d] |
        {regs: s.regs[0..i.r] + [nv] + s.regs[i.r+1..], best: CASE WHEN nv > s.best THEN nv ELSE s.best END}])
      ELSE s END]))
LET part1 = coll.max(final.regs)
LET part2 = final.best
RETURN part1, part2;
