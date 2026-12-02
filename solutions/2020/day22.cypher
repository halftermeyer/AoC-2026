// Advent of Code 2020 - Day 22: Crab Combat
// https://adventofcode.com/2020/day/22
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 306, part 2 = 291.
// Part 1: one reduce step per round until a deck is empty.
// Part 2: the recursion becomes an explicit stack of games [deck1, deck2, seen, card1, card2] (card1/2 are
// the cards dealt when the game below it was started). Each reduce step plays one round of the top game,
// or ends it and gives the two pending cards to the winner in the game below. "seen" is one string of
// '|deck1/deck2|' keys, tested with CONTAINS. A sub-game where player 1 holds the highest card is won by
// player 1 without playing it (that card can never be lost: it is too big to recurse on).

CYPHER 25
LET decks = [b IN split($data, '\n\n') | [l IN split(trim(b), '\n')[1..] WHERE trim(l) <> '' | toInteger(trim(l))]]
LET p1 = reduce(s = decks, r IN range(1, 100000) |
  CASE WHEN size(s[0]) = 0 OR size(s[1]) = 0 THEN s
       WHEN s[0][0] > s[1][0] THEN [s[0][1..] + [s[0][0], s[1][0]], s[1][1..]]
       ELSE [s[0][1..], s[1][1..] + [s[1][0], s[0][0]]] END)
LET w1 = head([d IN p1 WHERE size(d) > 0])
LET p2 = reduce(s = {stack: [[decks[0], decks[1], '', null, null]], deck: null}, r IN range(1, 200000) |
  CASE
    WHEN s.deck IS NOT NULL THEN s
    // the top game is over: deck empty, or this configuration was seen before (player 1 wins)
    WHEN size(s.stack[-1][0]) = 0 OR size(s.stack[-1][1]) = 0
         OR s.stack[-1][2] CONTAINS '|' + string.join([x IN s.stack[-1][0] | toString(x)], ',') + '/'
                                    + string.join([x IN s.stack[-1][1] | toString(x)], ',') + '|' THEN
      CASE
        WHEN size(s.stack) = 1 THEN
          {stack: s.stack, deck: CASE WHEN size(s.stack[-1][0]) > 0 THEN s.stack[-1][0] ELSE s.stack[-1][1] END}
        WHEN size(s.stack[-1][0]) > 0 THEN
          {stack: s.stack[..-2] + [[s.stack[-2][0] + [s.stack[-2][3], s.stack[-2][4]], s.stack[-2][1], s.stack[-2][2], null, null]],
           deck: null}
        ELSE
          {stack: s.stack[..-2] + [[s.stack[-2][0], s.stack[-2][1] + [s.stack[-2][4], s.stack[-2][3]], s.stack[-2][2], null, null]],
           deck: null}
      END
    // recurse, unless player 1 holds the highest card of the sub-game
    WHEN size(s.stack[-1][0]) > s.stack[-1][0][0] AND size(s.stack[-1][1]) > s.stack[-1][1][0]
         AND coll.max(s.stack[-1][0][1..s.stack[-1][0][0] + 1]) < coll.max(s.stack[-1][1][1..s.stack[-1][1][0] + 1]) THEN
      {stack: s.stack[..-1] + [
         [s.stack[-1][0][1..], s.stack[-1][1][1..],
          s.stack[-1][2] + '|' + string.join([x IN s.stack[-1][0] | toString(x)], ',') + '/'
                         + string.join([x IN s.stack[-1][1] | toString(x)], ',') + '|',
          s.stack[-1][0][0], s.stack[-1][1][0]],
         [s.stack[-1][0][1..s.stack[-1][0][0] + 1], s.stack[-1][1][1..s.stack[-1][1][0] + 1], '', null, null]],
       deck: null}
    // player 1 wins the round: higher card, or a sub-game player 1 is sure to win
    WHEN s.stack[-1][0][0] > s.stack[-1][1][0]
         OR (size(s.stack[-1][0]) > s.stack[-1][0][0] AND size(s.stack[-1][1]) > s.stack[-1][1][0]) THEN
      {stack: s.stack[..-1] + [[s.stack[-1][0][1..] + [s.stack[-1][0][0], s.stack[-1][1][0]], s.stack[-1][1][1..],
          s.stack[-1][2] + '|' + string.join([x IN s.stack[-1][0] | toString(x)], ',') + '/'
                         + string.join([x IN s.stack[-1][1] | toString(x)], ',') + '|', null, null]],
       deck: null}
    ELSE
      {stack: s.stack[..-1] + [[s.stack[-1][0][1..], s.stack[-1][1][1..] + [s.stack[-1][1][0], s.stack[-1][0][0]],
          s.stack[-1][2] + '|' + string.join([x IN s.stack[-1][0] | toString(x)], ',') + '/'
                         + string.join([x IN s.stack[-1][1] | toString(x)], ',') + '|', null, null]],
       deck: null}
  END)
RETURN reduce(t = 0, i IN range(0, size(w1) - 1) | t + w1[i] * (size(w1) - i)) AS part1,
       reduce(t = 0, i IN range(0, size(p2.deck) - 1) | t + p2.deck[i] * (size(p2.deck) - i)) AS part2;
