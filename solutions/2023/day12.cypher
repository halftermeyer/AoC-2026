// Advent of Code 2023 - Day 12: Hot Springs  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/12
// Port: the graph model is kept (Line, Spring chains linked by NEXT, labels OK / NOK / UNKNOWN, Head / Tail);
// apoc.nodes.link -> UNWIND range + CREATE.
// NOT faithful for the counting: the notebook generates one Cypher QPP per line in Python
// ("MATCH (head) (()-->(:OK|UNKNOWN))* (()-->(g_0:NOK|UNKNOWN)){3} (()-->(:OK|UNKNOWN))+ ...") and runs it with
// apoc.periodic.iterate + apoc.cypher.runWrite. QPP quantifiers must be literals and Relate has no eval, so a
// generated query per line cannot run. Part 1 instead walks the Spring chains from the Heads in a fixed-point loop,
// carrying on each spring the number of ways to be in each state of the line's pattern automaton
// ('.' + '#'*g1 + '.' + ... + '#'*gk + '.'), which counts the same arrangements as the QPP's DISTINCT groups.
// Part 2 is pure Python in the notebook (memoised recursion): written here in the 2025 style, the same automaton
// as a reduce over the unfolded row, no graph.

CYPHER 25
UNWIND range(0, size(split($data, '\n')) - 1) AS ix
LET line = split($data, '\n')[ix]
LET row = split(line, ' ')[0], groups = [g IN split(split(line, ' ')[1], ',') | toInteger(g)]
CREATE (:Line {id: ix, row: row, groups: groups,
               pat: split('.' + string.join([g IN groups | string.join([i IN range(1, g) | '#'], '')], '.') + '.', '')});

MATCH (line:Line)
WITH line.row AS row, line.id AS id
WITH split(row, '') AS cs, id
CALL (cs, id) {
  UNWIND cs AS c
  CREATE (s:Spring {row_id: id, state: c})
  WITH collect(s) AS springs
  UNWIND range(0, size(springs) - 2) AS i
  WITH springs[i] AS a, springs[i + 1] AS b
  CREATE (a)-[:NEXT]->(b)
};

MATCH (s:Spring)
WHERE NOT EXISTS {()-[:NEXT]->(s)}
SET s:First;

MATCH (s:Spring)
WHERE NOT EXISTS {(s)-[:NEXT]->()}
SET s:Last;

MATCH (s:Spring {state:'.'})
SET s:OK;

MATCH (s:Spring {state:'#'})
SET s:NOK;

MATCH (s:Spring {state:'?'})
SET s:UNKNOWN;

MATCH (f:First)
MERGE (h:Head {row_id:f.row_id})
MERGE (h)-[:NEXT]->(f);

MATCH (l:Last)
MERGE (t:Tail {row_id:l.row_id})
MERGE (l)-[:NEXT]->(t);

// replaces the generated QPPs: ways[j] = number of arrangements of the springs so far ending in pattern state j
MATCH (h:Head), (line:Line {id: h.row_id})
SET h.pat = line.pat, h.ways = [j IN range(0, size(line.pat) - 1) | CASE j WHEN 0 THEN 1 ELSE 0 END], h:Frontier;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  MATCH (a:Frontier)-[:NEXT]->(b)
  REMOVE a:Frontier
  WITH a, b, a.pat AS pat, a.ways AS ways, coalesce(b.state, '.') AS c
  SET b.pat = pat, b:Frontier,
      b.ways = [j IN range(0, size(pat) - 1) |
                 CASE WHEN pat[j] = '.' AND c <> '#' THEN ways[j] ELSE 0 END
               + CASE WHEN j > 0 AND (c = '?' OR c = pat[j]) THEN ways[j - 1] ELSE 0 END]
  WITH count(*) AS n
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS walk_rounds;

// the Tail has read one extra '.', so the arrangements end in the trailing '.' state
MATCH (h:Tail)
SET h.matches = h.ways[-1];

MATCH (h:Tail)
RETURN sum(h.matches) AS part1;

CYPHER 25
UNWIND split($data, '\n') AS line
LET row = string.join([i IN range(1, 5) | split(line, ' ')[0]], '?') + '.',
    groups = [g IN split(string.join([i IN range(1, 5) | split(line, ' ')[1]], ','), ',') | toInteger(g)]
LET pat = split('.' + string.join([g IN groups | string.join([i IN range(1, g) | '#'], '')], '.') + '.', '')
LET ways = reduce(ways = [j IN range(0, size(pat) - 1) | CASE j WHEN 0 THEN 1 ELSE 0 END], c IN split(row, '') |
             [j IN range(0, size(pat) - 1) |
                 CASE WHEN pat[j] = '.' AND c <> '#' THEN ways[j] ELSE 0 END
               + CASE WHEN j > 0 AND (c = '?' OR c = pat[j]) THEN ways[j - 1] ELSE 0 END])
RETURN sum(ways[-1]) AS part2;
