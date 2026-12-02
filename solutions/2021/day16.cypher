// Advent of Code 2021 - Day 16: Packet Decoder  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/16
// The original solves part 1: bits as a linked list, the packet grammar as a :State automaton, drawn on
// arrows.app (automaton.json) and written below as one CREATE.
// Part 2 (new): the automaton's :Queue tokens, in bit order, are evaluated by a stack machine in one reduce
// (an operator frame closes when its bit length or subpacket count is reached).
// Example = the first part 1 example (version sum 16); example 2 = a part 2 example (value 1).

MATCH (n) DETACH DELETE n;
CREATE CONSTRAINT bit_pos IF NOT EXISTS FOR (b:Bit) REQUIRE (b.pos) IS NODE KEY;
WITH "0 = 0000
1 = 0001
2 = 0010
3 = 0011
4 = 0100
5 = 0101
6 = 0110
7 = 0111
8 = 1000
9 = 1001
A = 1010
B = 1011
C = 1100
D = 1101
E = 1110
F = 1111" AS hex2bin_map
WITH split(hex2bin_map, '\n') AS hex2bin_map
UNWIND hex2bin_map AS hex2bin
WITH split(hex2bin, ' = ') AS hex2bin
WITH hex2bin[0] AS hex, hex2bin[1] AS bin
MERGE (hexa:Hexa {string_repr: hex})
MERGE (binary:Binary {string_repr: bin})
MERGE (hexa)-[:HEX2BIN]->(binary);

// (LOAD CSV -> $data)
WITH split($data,'') AS line
UNWIND [i IN range(0,size(line)-1) | [i, line[i]]] AS xdigit
WITH xdigit[0] AS pos, xdigit[1] AS xdigit
CREATE (xd:XDigit {pos: pos, xdigit: xdigit});

// CREATE chained list
MATCH (xd:XDigit)
MATCH (next:XDigit {pos: xd.pos +1})
CREATE (xd)-[:NEXT_XDIGIT]->(next);

// Convert to binary
MATCH (xd:XDigit), (hexa:Hexa)-[:HEX2BIN]->(binary:Binary)
WHERE xd.xdigit = hexa.string_repr
SET xd.binVal = binary.string_repr;

// CREATE bits
MATCH (xd:XDigit)
WITH [i IN range(0, 3) | [i, split(xd.binVal,'')[i]]] AS bits, xd
UNWIND bits AS bit
WITH 4 * xd.pos + bit[0] AS pos, bit[1] AS bit
CREATE (:Bit {pos: pos, bit: toInteger(bit)});

// CREATE chained list
MATCH (b:Bit)
MATCH (next:Bit {pos: b.pos +1})
CREATE (b)-[:NEXT_BIT]->(next);

CREATE (b:Bit:Processed {pos: -1})
MERGE (first:Bit {pos: 0})
CREATE (b)-[:NEXT_BIT]->(first);

// CREATE AUTOMATON (built with https://arrows.app/ import automaton.json)
CREATE (n5:State:EndPacket {type: "subpacketsLength", length: 15})-[:NEXT]->
(n0:State:Initial {type: "version", length: 3})-[:NEXT]->
(n1:State {type: "typeID", length: 3})-[:NEXT {val: [4]}]->
(n2:State {type: "number", length: 5})-[:NEXT {val: [16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31]}]->
(n2)-[:NEXT {val: [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]}]->(n0),
(n1)-[:NEXT {val: [0,1,2,3,5,6,7]}]->(n3:State {type: "lengthTypeID", length: 1})-[:NEXT {val: [0]}]->(n5),
(n3)-[:NEXT {val: [1]}]->(:State:EndPacket {type: "subpacketsNumber", length: 11})-[:NEXT]->(n0);

//CREATE QUEUE

MATCH (initial:State:Initial)
CREATE (q:Queue:Head:Tail)
MERGE (q)-[:TODO]->(initial)
RETURN q, initial;

// (apoc.periodic.commit -> fixed-point loop; apoc.coll.contains -> IN)
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // PARSING STEP
  MATCH (tail:Tail)-[:TODO]->(state:State)
  REMOVE tail:Tail
  WITH tail, state
  MATCH p=(last:Processed)-[:NEXT_BIT]->(first:Bit)-[:NEXT_BIT*1..14]-(b:Bit)
  WHERE NOT first:Processed
  WITH tail, state, nodes(p) AS bits
  UNWIND bits AS bit
  WITH DISTINCT bit, tail, state ORDER BY bit.pos
  WITH collect(bit) AS bits, tail, state
  WITH bits [1..state.length + 1] AS bits, tail, state
  FOREACH (bit IN bits | SET bit:Processed)
  WITH reduce(acc=0, bit IN bits | acc * 2 + bit.bit) AS val,
      tail, state, bits, bits[0] AS first_bit, bits[-1] AS last_bit
  CREATE (q:Queue:Tail {type: state.type, val:val})
  MERGE (tail)-[:QUEUE_NEXT]->(q)
  MERGE (q)-[:FIRST_BIT]->(first_bit)
  MERGE (q)-[:LAST_BIT]->(last_bit)
  SET q.length = state.length
  WITH q, val, tail, state, bits
  WITH q, val, tail, state, bits
  MATCH (state)-[r:NEXT]->(next_step:State)
  WHERE r.val IS NULL OR val IN r.val
  WITH q, val, tail, state, bits, next_step
  MERGE (q)-[:TODO]->(next_step)
  WITH count(*) AS limit
  RETURN CASE WHEN limit = 0 THEN 1/0 ELSE limit END AS limit
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS steps;

MATCH (q:Queue)
WHERE q.type = "version"
RETURN sum(q.val) AS part1;

// Part 2
CYPHER 25
MATCH (q:Queue)-[:FIRST_BIT]->(f:Bit), (q)-[:LAST_BIT]->(l:Bit)
WITH q, f, l ORDER BY f.pos
WITH collect([q.type, q.val, l.pos]) AS toks
LET res = reduce(st = {stack: [], lit: 0, res: null}, t IN toks |
  CASE
    WHEN st.res IS NOT NULL OR t[0] IN ['version', 'lengthTypeID'] THEN st
    WHEN t[0] = 'typeID' THEN CASE WHEN t[1] = 4 THEN {stack: st.stack, lit: 0, res: null}
      ELSE {stack: st.stack + [{op: t[1], mode: null, lim: null, vals: []}], lit: 0, res: null} END
    WHEN t[0] IN ['subpacketsLength', 'subpacketsNumber'] THEN
      {stack: st.stack[0..-1] + [{op: last(st.stack).op, vals: [],
         mode: CASE t[0] WHEN 'subpacketsLength' THEN 'len' ELSE 'num' END,
         lim: CASE t[0] WHEN 'subpacketsLength' THEN t[2] + t[1] ELSE t[1] END}], lit: 0, res: null}
    WHEN t[1] >= 16 THEN {stack: st.stack, lit: st.lit * 16 + t[1] - 16, res: null}
    ELSE
      // a literal ends at bit t[2]: give its value to the open frame, closing frames while they are complete
      reduce(r0 = null, e IN [reduce(c = {stack: st.stack, v: st.lit * 16 + t[1], done: false, res: null}, _ IN range(0, 200) |
        CASE WHEN c.done THEN c
        WHEN size(c.stack) = 0 THEN {stack: [], v: c.v, done: true, res: c.v}
        ELSE reduce(r = null, top IN [last(c.stack)] | reduce(r2 = null, nv IN [top.vals + [c.v]] |
          CASE WHEN (top.mode = 'len' AND t[2] = top.lim) OR (top.mode = 'num' AND size(nv) = top.lim) THEN
            {stack: c.stack[0..-1], done: false, res: null, v: CASE top.op
              WHEN 0 THEN reduce(a = 0, x IN nv | a + x)
              WHEN 1 THEN reduce(a = 1, x IN nv | a * x)
              WHEN 2 THEN reduce(a = nv[0], x IN nv | CASE WHEN x < a THEN x ELSE a END)
              WHEN 3 THEN reduce(a = nv[0], x IN nv | CASE WHEN x > a THEN x ELSE a END)
              WHEN 5 THEN CASE WHEN nv[0] > nv[1] THEN 1 ELSE 0 END
              WHEN 6 THEN CASE WHEN nv[0] < nv[1] THEN 1 ELSE 0 END
              ELSE CASE WHEN nv[0] = nv[1] THEN 1 ELSE 0 END END}
          ELSE {stack: c.stack[0..-1] + [{op: top.op, mode: top.mode, lim: top.lim, vals: nv}], v: null, done: true, res: null} END))
        END)] | {stack: e.stack, lit: 0, res: e.res})
  END)
RETURN res.res AS part2;
