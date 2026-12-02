// Advent of Code 2016 - Day 12: Leonardo's Monorail  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2016/day/12
// Port: range(1, 50000000) is over Relate's single-value limit (3 GB list): the 50M-step reduce is split into
// 5000 outer x 10000 inner steps, and the outer loop skips the inner one once the program has halted.
// AoC 2016 Day 12: Leonardo's Monorail — assembunny VM
// CS: Register VM (cpy/inc/dec/jnz) | Graph: none
// Needs 50M iterations for Part 2

CYPHER 25
LET program = [l IN split($data, '\n') WHERE size(l) > 0 | split(l, ' ')]

LET run = [init_c IN [0, 1] |
  reduce(s0={a:0,b:0,c:init_c,d:0,ip:0}, _o IN range(1, 5000) |
  CASE WHEN s0.ip<0 OR s0.ip>=size(program) THEN s0 ELSE
  reduce(s=s0, _ IN range(1, 10000) |
    CASE WHEN s.ip<0 OR s.ip>=size(program) THEN s ELSE
      head([i IN [program[s.ip]] | head([gv IN [
        CASE i[1] WHEN 'a' THEN s.a WHEN 'b' THEN s.b WHEN 'c' THEN s.c WHEN 'd' THEN s.d ELSE toInteger(i[1]) END] |
        CASE i[0]
          WHEN 'cpy' THEN head([v IN [gv] | CASE i[2] WHEN 'a' THEN {a:v,b:s.b,c:s.c,d:s.d,ip:s.ip+1} WHEN 'b' THEN {a:s.a,b:v,c:s.c,d:s.d,ip:s.ip+1} WHEN 'c' THEN {a:s.a,b:s.b,c:v,d:s.d,ip:s.ip+1} WHEN 'd' THEN {a:s.a,b:s.b,c:s.c,d:v,ip:s.ip+1} END])
          WHEN 'inc' THEN CASE i[1] WHEN 'a' THEN {a:s.a+1,b:s.b,c:s.c,d:s.d,ip:s.ip+1} WHEN 'b' THEN {a:s.a,b:s.b+1,c:s.c,d:s.d,ip:s.ip+1} WHEN 'c' THEN {a:s.a,b:s.b,c:s.c+1,d:s.d,ip:s.ip+1} WHEN 'd' THEN {a:s.a,b:s.b,c:s.c,d:s.d+1,ip:s.ip+1} END
          WHEN 'dec' THEN CASE i[1] WHEN 'a' THEN {a:s.a-1,b:s.b,c:s.c,d:s.d,ip:s.ip+1} WHEN 'b' THEN {a:s.a,b:s.b-1,c:s.c,d:s.d,ip:s.ip+1} WHEN 'c' THEN {a:s.a,b:s.b,c:s.c-1,d:s.d,ip:s.ip+1} WHEN 'd' THEN {a:s.a,b:s.b,c:s.c,d:s.d-1,ip:s.ip+1} END
          WHEN 'jnz' THEN CASE WHEN gv<>0 THEN {a:s.a,b:s.b,c:s.c,d:s.d,ip:s.ip+CASE i[2] WHEN 'a' THEN s.a WHEN 'b' THEN s.b WHEN 'c' THEN s.c WHEN 'd' THEN s.d ELSE toInteger(i[2]) END} ELSE {a:s.a,b:s.b,c:s.c,d:s.d,ip:s.ip+1} END
          ELSE s END
      ])]) END
  ) END
  ).a
]

RETURN run[0] AS part1, run[1] AS part2;
