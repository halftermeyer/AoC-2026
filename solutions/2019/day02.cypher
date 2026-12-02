// Advent of Code 2019 - Day 2: 1202 Program Alarm
// https://adventofcode.com/2019/day/2
// Intcode with opcodes 1, 2, 99 only: the instruction pointer always moves by 4, so a run is at most size/4 steps
// of a reduce whose state is {mem, ip, halted}. Part 2 tries all 100 x 100 (noun, verb) pairs.
// Example: the page's program, run with its own values at addresses 1 and 2 (noun 9, verb 10); it has no part 2.
// @example-params {noun: 9, verb: 10}

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(x)]
LET noun = coalesce($noun, 12)
LET verb = coalesce($verb, 2)
LET mem0 = [prog[0], noun, verb] + prog[3..]
LET final = reduce(s = {mem: mem0, ip: 0, halted: false}, step IN range(0, size(prog) / 4) |
  CASE WHEN s.halted OR NOT s.mem[s.ip] IN [1, 2] THEN {mem: s.mem, ip: s.ip, halted: true}
  ELSE head([v IN [CASE s.mem[s.ip] WHEN 1 THEN s.mem[s.mem[s.ip + 1]] + s.mem[s.mem[s.ip + 2]]
                                    ELSE s.mem[s.mem[s.ip + 1]] * s.mem[s.mem[s.ip + 2]] END] |
         {mem: [i IN range(0, size(s.mem) - 1) | CASE i WHEN s.mem[s.ip + 3] THEN v ELSE s.mem[i] END],
          ip: s.ip + 4, halted: false}])
  END)
RETURN final.mem[0] AS part1;

CYPHER 25
LET prog = [x IN split(trim($data), ',') | toInteger(x)]
LET target = coalesce($target, 19690720)
UNWIND range(0, 99) AS noun
UNWIND range(0, 99) AS verb
LET mem0 = [prog[0], noun, verb] + prog[3..]
LET final = reduce(s = {mem: mem0, ip: 0, halted: false}, step IN range(0, size(prog) / 4) |
  CASE WHEN s.halted OR NOT s.mem[s.ip] IN [1, 2] THEN {mem: s.mem, ip: s.ip, halted: true}
  ELSE head([v IN [CASE s.mem[s.ip] WHEN 1 THEN s.mem[s.mem[s.ip + 1]] + s.mem[s.mem[s.ip + 2]]
                                    ELSE s.mem[s.mem[s.ip + 1]] * s.mem[s.mem[s.ip + 2]] END] |
         {mem: [i IN range(0, size(s.mem) - 1) | CASE i WHEN s.mem[s.ip + 3] THEN v ELSE s.mem[i] END],
          ip: s.ip + 4, halted: false}])
  END)
RETURN min(CASE WHEN final.mem[0] = target THEN 100 * noun + verb END) AS part2;
