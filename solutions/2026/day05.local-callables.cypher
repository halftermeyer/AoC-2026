// Advent of Code 2026 - Day 5, exploratory variant: the same breadth-first search with a local function per button.
// DEFINE FUNCTION is a Relate preview (local-callables). A function's body returns one value
// (LIMIT 1 or an aggregate), it can't call itself, and it only exists in its own statement.
// @preview local-callables
// @params {presses: 3, digits: 4}
// @example-params {presses: 3, digits: 4}

// part 1
DEFINE FUNCTION octal(v) {
  // the octal digits of v, read as a decimal number
  RETURN reduce(o = {n: v, r: 0, p: 1}, i IN range(1, 30) |
    {n: o.n / 8, r: o.r + o.n % 8 * o.p, p: CASE WHEN o.n > 0 THEN o.p * 10 ELSE o.p END}).r AS r LIMIT 1
}
DEFINE FUNCTION press(b, v) {
  // the value on the screen after pressing button b on value v
  RETURN CASE
    WHEN b = 'bksp' THEN v / 10
    WHEN b = 'oct' THEN octal(v)
    WHEN b STARTS WITH '*' THEN v * toInteger(substring(b, 1))
    WHEN b STARTS WITH '/' THEN v / toInteger(substring(b, 1))
    WHEN b CONTAINS '->' THEN toInteger(replace(toString(v), split(b, '->')[0], split(b, '->')[1]))
    WHEN v = 0 THEN toInteger(b)
    ELSE toInteger(toString(v) + b)
  END AS r LIMIT 1
}
DEFINE FUNCTION round(seen, buttons) {
  // every button pressed on every value, plus the values themselves, without duplicates
  RETURN coll.distinct(seen + [x IN range(0, size(seen) * size(buttons) - 1) |
    press(buttons[x % size(buttons)], seen[x / size(buttons)])]) AS r LIMIT 1
}
LET buttons = [b IN split(replace(replace($data, '[', ''), ']', ' '), ' ') WHERE trim(b) <> '' | trim(b)]
RETURN reduce(total = 0, v IN reduce(seen = [0], i IN range(1, $presses) | round(seen, buttons)) | total + v) AS part1;

// part 2: a press past 4 digits does nothing; rounds until nothing new appears. Here one function call per round,
// with the button logic inline: every local function call counts against Relate's budget of 1,000,000 nested
// evaluations per statement, and a call per press (~1.1M presses) exceeds it (FEEDBACK-2015-2023.md 3.11).
DEFINE FUNCTION round(seen, buttons, top) {
  // every button pressed on every value (a press past `top` leaves the value), plus the values, without duplicates
  RETURN coll.distinct(seen + [x IN range(0, size(seen) * size(buttons) - 1) |
    reduce(w = null, v IN [seen[x / size(buttons)]] | reduce(w2 = null, b IN [buttons[x % size(buttons)]] |
      reduce(w3 = null, t IN [CASE
          WHEN b = 'bksp' THEN v / 10
          WHEN b = 'oct' THEN reduce(o = {n: v, r: 0, p: 1}, i IN range(1, 30) |
                                {n: o.n / 8, r: o.r + o.n % 8 * o.p, p: CASE WHEN o.n > 0 THEN o.p * 10 ELSE o.p END}).r
          WHEN b STARTS WITH '*' THEN v * toInteger(substring(b, 1))
          WHEN b STARTS WITH '/' THEN v / toInteger(substring(b, 1))
          WHEN b CONTAINS '->' THEN toInteger(replace(toString(v), split(b, '->')[0], split(b, '->')[1]))
          WHEN v = 0 THEN toInteger(b)
          ELSE toInteger(toString(v) + b)
        END] | CASE WHEN t > top THEN v ELSE t END)))]) AS r LIMIT 1
}
LET buttons = [b IN split(replace(replace($data, '[', ''), ']', ' '), ' ') WHERE trim(b) <> '' | trim(b)]
LET top = toInteger(10 ^ $digits) - 1
LET reached = reduce(s = {seen: [0], done: false}, i IN range(1, top + 1) |
  CASE WHEN s.done THEN s ELSE
    reduce(r = null, next IN [round(s.seen, buttons, top)] | {seen: next, done: size(next) = size(s.seen)}) END).seen
RETURN reduce(total = 0, v IN reached | total + v) AS part2;
