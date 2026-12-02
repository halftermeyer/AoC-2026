// Advent of Code 2023 - Day 4: Scratchcards  (ported from github.com/halftermeyer/AoC-2023)
// https://adventofcode.com/2023/day/4
// Port: the Python cell building $scratch_cards ({card, winning, had}) -> list comprehension over $data;
// the two queries are unchanged (no graph in the original either).

CYPHER 25
LET scratch_cards = [line IN split($data, '\n') WHERE line <> '' |
  {card: toInteger(trim(substring(split(line, ':')[0], 5))),
   winning: [n IN split(split(split(line, ':')[1], '|')[0], ' ') WHERE n <> '' | toInteger(n)],
   had: [n IN split(split(split(line, ':')[1], '|')[1], ' ') WHERE n <> '' | toInteger(n)]}]
UNWIND scratch_cards AS card
WITH size([h IN card.had WHERE h IN card.winning]) AS wins
WITH CASE wins WHEN 0 THEN 0 ELSE toInteger(2^(wins-1)) END AS score
RETURN sum(score) AS part1;

CYPHER 25
LET scratch_cards = [line IN split($data, '\n') WHERE line <> '' |
  {card: toInteger(trim(substring(split(line, ':')[0], 5))),
   winning: [n IN split(split(split(line, ':')[1], '|')[0], ' ') WHERE n <> '' | toInteger(n)],
   had: [n IN split(split(split(line, ':')[1], '|')[1], ' ') WHERE n <> '' | toInteger(n)]}]
UNWIND scratch_cards AS card
WITH size([h IN card.had WHERE h IN card.winning]) AS wins
WITH collect(wins) AS wins
WITH [ix IN range(0, size(wins)-1) | [1,wins[ix]]] AS accumulator
WITH reduce(acc=accumulator, ix IN range(0, size(accumulator)-1) |
    [ix_acc IN range(0,size(acc)-1) | CASE ix < ix_acc <= ix + acc[ix][1]
        WHEN TRUE THEN [ acc[ix_acc][0] + acc[ix][0]  , acc[ix_acc][1]]
        ELSE acc[ix_acc] END ]) AS processed
UNWIND processed AS card
RETURN sum(card[0]) AS part2;
