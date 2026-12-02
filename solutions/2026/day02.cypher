// Advent of Code 2026 - Day 2: Fulminating Farmland
// https://adventofcode.com/2026/day/2
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: obbvb (part 1 = 16). Example 2: rybryb (part 2 example, rearranged total = 32).

// part 1
LET instructions = split($data, '')
LET cycle="roygbv"
LET initial_color="r"
LET initial_pos=string.indexOf(cycle, initial_color)
UNWIND reduce(state={current_pos:initial_pos, dists:[]},
  instr IN instructions|
      {
      current_pos:string.indexOf(cycle, instr),
      dists:state.dists + [
        CASE string.indexOf(cycle, instr)
        WHEN > state.current_pos
        THEN string.indexOf(cycle, instr)-state.current_pos
        WHEN = state.current_pos
        THEN char_length(cycle)
        ELSE char_length(cycle)-(state.current_pos - string.indexOf(cycle, instr)) END
      ]
      }).dists AS dist
RETURN sum(dist) AS part1;
