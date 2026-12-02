// Advent of Code 2021 - Day 3: Binary Diagnostic  (ported from github.com/halftermeyer/AoC2021WithCypher)
// https://adventofcode.com/2021/day/3

// part 1

CYPHER 25
UNWIND split($data, '\n') AS line
WITH line LIMIT 1
WITH size(line) AS length
WITH [x IN range(0, length - 1) | 0] AS zero_list
CREATE (acc:Tmp {id: "acc"})
SET acc.ones = zero_list
SET acc.zeros = zero_list;

// (apoc.coll.set(list, i, v) -> list[..i] + [v] + list[i+1..])
CYPHER 25
MATCH (acc:Tmp)
UNWIND split($data, '\n') AS line
WITH split(line, '') AS line, acc
WITH collect(line) AS lines, acc
FOREACH (line IN lines |
    FOREACH (i IN range(0, size(line) - 1) |
        SET acc.ones = acc.ones[..i] + [acc.ones[i] + toInteger(line[i])] + acc.ones[i + 1..]
        SET acc.zeros = acc.zeros[..i] + [acc.zeros[i] + 1 - toInteger(line[i])] + acc.zeros[i + 1..]
    )
);

MATCH (acc:Tmp)
SET acc.moreOnes = [i IN range(0, size(acc.ones) - 1) | CASE acc.ones[i] > acc.zeros[i] WHEN true THEN 1 ELSE 0 END]
SET acc.moreZeros = [i IN range(0, size(acc.ones) - 1) | CASE acc.zeros[i] > acc.ones[i] WHEN true THEN 1 ELSE 0 END];

// (apoc.coll.sum -> reduce)
MATCH (acc:Tmp)
WITH acc, size(acc.ones) AS len
SET acc.gamma = reduce(s = 0, x IN [i IN range(0, len - 1) | acc.moreOnes[i] * 2^(len-1-i)] | s + x)
SET acc.epsilon = reduce(s = 0, x IN [i IN range(0, len - 1) | acc.moreZeros[i] * 2^(len-1-i)] | s + x);

MATCH (acc:Tmp) RETURN toInteger(acc.epsilon * acc.gamma) AS part1;

// part 2

MATCH (n) DELETE n;

CYPHER 25
UNWIND split($data, '\n') AS line
WITH split(line, '') AS line
WITH collect(line) AS lines
FOREACH (l_num IN range(0, size(lines)-1) |
    CREATE (c:Command {id: "c_"+l_num, command: lines[l_num], majorityTimes: 0, minorityTimes: 0})
);

CREATE (:Counter {iteration: 0});

// (apoc.periodic.commit -> fixed-point loop)
CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
    MATCH (cnt:Counter) WITH cnt LIMIT 1 WITH cnt.iteration AS i, cnt
    SET cnt.iteration = cnt.iteration + 1
    WITH i
    MATCH (c:Command) WHERE c.majorityTimes = i
    WITH count(c.command[i]) AS effective, toInteger(c.command[i]) AS tieBreaker, c.command[i] AS bit, i
    ORDER BY effective DESC, tieBreaker DESC LIMIT 1
    MATCH (maj:Command) WHERE maj.majorityTimes = i AND maj.command[i] = bit
    SET maj.majorityTimes = maj.majorityTimes + 1
    RETURN CASE count(*) WHEN 0 THEN 1/0 ELSE 1 END AS processed
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN sum(processed) AS _;

MATCH (cnt:Counter) SET cnt.iteration = 0;

CYPHER 25
UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
    MATCH (cnt:Counter) WITH cnt LIMIT 1 WITH cnt.iteration AS i, cnt
    SET cnt.iteration = cnt.iteration + 1
    WITH i
    MATCH (c:Command) WHERE c.minorityTimes = i
    WITH count(c.command[i]) AS effective, toInteger(c.command[i]) AS tieBreaker, c.command[i] AS bit, i
    ORDER BY effective ASC, tieBreaker ASC LIMIT 1
    MATCH (min:Command) WHERE min.minorityTimes = i AND min.command[i] = bit
    SET min.minorityTimes = min.minorityTimes + 1
    RETURN CASE count(*) WHEN 0 THEN 1/0 ELSE 1 END AS processed
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN sum(processed) AS _;

// (original hard-coded 12 bits: range(0, 11) and 2^(12-1-i); here the width is size(command) so the example runs)
MATCH (alwaysMaj:Command) WITH alwaysMaj ORDER BY alwaysMaj.majorityTimes DESC LIMIT 1
MATCH (alwaysMin:Command) WITH alwaysMaj, alwaysMin ORDER BY alwaysMin.minorityTimes DESC LIMIT 1
WITH alwaysMin, alwaysMaj, size(alwaysMaj.command) AS len
WITH reduce(s = 0, x IN [i IN range(0, len - 1) | toInteger(alwaysMin.command[i]) * 2^(len-1-i)] | s + x) AS co2,
     reduce(s = 0, x IN [i IN range(0, len - 1) | toInteger(alwaysMaj.command[i]) * 2^(len-1-i)] | s + x) AS oxy
RETURN toInteger(co2 * oxy) AS part2;
