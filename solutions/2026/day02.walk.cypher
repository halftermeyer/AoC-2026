// Advent of Code 2026 - Day 2, exploratory variant: part 1 as a walk on a ring of colors.
// The waypoints repeat roygbv, so they fold into a ring of 6 nodes. The robot's trip is a walk on it,
// and the distance is the number of hops. allReduce tracks which instruction the walk is on, and cuts
// any walk that goes 6 hops without reaching its next color (it has finished, or went the wrong way).
// Only for short programs (the examples): walks are bounded at 100 hops here, because a long ->* walk
// overflows the browser's WebAssembly stack (~250 hops in Chrome), and your input needs ~3,500.
// The main solution's reduce does the same walk, one move at a time.

CYPHER 25
LET cycle = "roygbv"
UNWIND range(0, char_length(cycle) - 1) AS i
CREATE (:Waypoint {i: i, color: substring(cycle, i, 1)});

MATCH (a:Waypoint), (b:Waypoint {i: (a.i + 1) % 6})
CREATE (a)-[:NEXT]->(b);

// part 1: the shortest walk from red that meets the program's colors in order
CYPHER 25
LET prog = split($data, '')
MATCH (start:Waypoint {color: 'r'})
MATCH REPEATABLE ELEMENTS p = (start)-[:NEXT]->{1,100}(:Waypoint)
  WHERE allReduce(st = {k: 0, idle: 0}, w IN nodes(p)[1..] |
          CASE WHEN w.color = prog[st.k] THEN {k: st.k + 1, idle: 0} ELSE {k: st.k, idle: st.idle + 1} END,
          st.idle < 6)
    AND last(nodes(p)).color = prog[-1]
    AND reduce(k = 0, w IN nodes(p)[1..] | k + CASE WHEN w.color = prog[k] THEN 1 ELSE 0 END) = size(prog)
RETURN min(length(p)) AS part1;
