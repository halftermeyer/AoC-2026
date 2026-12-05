// Advent of Code 2026 - Day 5: Rhythmic Factory (graph variant)
// https://adventofcode.com/2026/day/5
// $data = puzzle input. Statements end with ';' at end of line.
// Values on the screen are (:Value {v}) nodes and each press is a [:PRESS {button}] relationship: a fixed-point loop
// grows the graph one press at a time from 0, then the answer sums the values reached.
// @params {presses: 3, digits: 4}
// @example-params {presses: 3, digits: 4}

CYPHER 25
CREATE INDEX value_v IF NOT EXISTS FOR (x:Value) ON (x.v);

CYPHER 25
LET buttons = [b IN split(replace(replace($data, '[', ''), ']', ' '), ' ') WHERE trim(b) <> '' | trim(b)]
UNWIND buttons AS b
CREATE (:Button {b: b});

CYPHER 25
CREATE (:Value:Frontier {v: 0, presses: 0});

// one round per press: every frontier value meets every button; new values form the next frontier.
// The round after the last press divides by zero, which stops the loop (and rolls that round back).
CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  WITH round, CASE WHEN round > $presses THEN 1 / 0 ELSE 0 END AS go
  MATCH (x:Frontier)
  REMOVE x:Frontier
  WITH round, x
  MATCH (button:Button)
  WITH round, x, button.b AS b, CASE
      WHEN button.b = 'bksp' THEN x.v / 10
      WHEN button.b = 'oct' THEN reduce(o = {n: x.v, r: 0, p: 1}, i IN range(1, 30) |
                            {n: o.n / 8, r: o.r + o.n % 8 * o.p, p: CASE WHEN o.n > 0 THEN o.p * 10 ELSE o.p END}).r
      WHEN button.b STARTS WITH '*' THEN x.v * toInteger(substring(button.b, 1))
      WHEN button.b STARTS WITH '/' THEN x.v / toInteger(substring(button.b, 1))
      WHEN button.b CONTAINS '->' THEN toInteger(replace(toString(x.v), split(button.b, '->')[0], split(button.b, '->')[1]))
      WHEN x.v = 0 THEN toInteger(button.b)
      ELSE toInteger(toString(x.v) + button.b)
    END AS w
  MERGE (y:Value {v: w})
    ON CREATE SET y.presses = round, y:Frontier
  MERGE (x)-[:PRESS {button: b}]->(y)
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 1
CYPHER 25
MATCH (x:Value)
RETURN sum(DISTINCT x.v) AS part1;

// part 2: no press limit, but a press past 4 digits does nothing. A second graph, (:Screen) nodes, grows from 0
// until a round finds no new value (no :Next frontier left): at most 10,000 nodes.
CYPHER 25
CREATE INDEX screen_v IF NOT EXISTS FOR (x:Screen) ON (x.v);

CYPHER 25
CREATE (:Screen:Next {v: 0});

CYPHER 25
UNWIND range(1, 1_000_000) AS round
CALL (round) {
  WITH round, CASE WHEN COUNT { (:Next) } = 0 THEN 1 / 0 ELSE 0 END AS go
  MATCH (x:Next)
  REMOVE x:Next
  WITH x
  MATCH (button:Button)
  WITH x, button.b AS b, CASE
      WHEN button.b = 'bksp' THEN x.v / 10
      WHEN button.b = 'oct' THEN reduce(o = {n: x.v, r: 0, p: 1}, i IN range(1, 30) |
                            {n: o.n / 8, r: o.r + o.n % 8 * o.p, p: CASE WHEN o.n > 0 THEN o.p * 10 ELSE o.p END}).r
      WHEN button.b STARTS WITH '*' THEN x.v * toInteger(substring(button.b, 1))
      WHEN button.b STARTS WITH '/' THEN x.v / toInteger(substring(button.b, 1))
      WHEN button.b CONTAINS '->' THEN toInteger(replace(toString(x.v), split(button.b, '->')[0], split(button.b, '->')[1]))
      WHEN x.v = 0 THEN toInteger(button.b)
      ELSE toInteger(toString(x.v) + button.b)
    END AS w
  WITH x, b, w WHERE w <> x.v AND w < toInteger(10 ^ $digits)  // past 4 digits the button does nothing
  MERGE (y:Screen {v: w})
    ON CREATE SET y:Next
  MERGE (x)-[:PRESS {button: b}]->(y)
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

// part 2
CYPHER 25
MATCH (x:Screen)
RETURN sum(DISTINCT x.v) AS part2;
