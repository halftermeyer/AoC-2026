// Advent of Code 2015 - Day 22: Wizard Simulator 20XX
// https://adventofcode.com/2015/day/22
// Search over spell sequences, one round (player turn + boss turn) at a time: every state of round r is a :S node
// (player hit points, mana, boss hit points, three effect timers, mana spent); each of the 5 spells gives a
// successor; successors are deduplicated (cheapest spend kept) and pruned against the best win found so far.
// Part 2 (hard) is the same loop with 1 hit point lost at the start of each player turn.
// Example 1: boss 13 hp / 8 damage, player 10 hp / 250 mana (part 1 = 226). Example 2: boss 14 hp (part 1 = 641).
// The examples give no part 2 answer (no win in hard mode: part 2 prints null).
// @example-params {hp: 10, mana: 250}
// @example2-params {hp: 10, mana: 250}

CREATE INDEX s_round IF NOT EXISTS FOR (s:S) ON (s.h, s.r);

UNWIND [0, 1] AS h
CREATE (:Best {h: h, v: 1_000_000_000})
CREATE (:S {h: h, r: 0, php: coalesce($hp, 50), mana: coalesce($mana, 500),
            bhp: toInteger(trim(split(split($data, '\n')[0], ':')[1])), sh: 0, po: 0, re: 0, spent: 0});

// part 1: rounds of (player turn, boss turn); round r expands the states of round r, keeps the cheapest
// spend per state for round r + 1 and lowers the best win; states already as costly as the best win are dropped
CYPHER 25
UNWIND range(0, 1_000_000) AS r
CALL (r) {
  MATCH (best:Best {h: 0})
  OPTIONAL MATCH (s:S {h: 0, r: r}) WHERE s.spent < best.v
  WITH best, collect(s) AS ss
  WITH best, ss, CASE size(ss) WHEN 0 THEN 1 / 0 ELSE 0 END AS go
  LET boss = [x IN split($data, '\n') WHERE trim(x) <> '' | toInteger(trim(split(x, ':')[1]))]
  UNWIND ss AS s
  // player turn: (hard mode: lose 1 hit point), effects apply, timers tick
  WITH best, boss[1] AS dmg, s.php - 0 AS p0, s.spent AS sp0,
       s.mana + CASE WHEN s.re > 0 THEN 101 ELSE 0 END AS m1,
       s.bhp - CASE WHEN s.po > 0 THEN 3 ELSE 0 END AS b1,
       CASE WHEN s.sh > 0 THEN s.sh - 1 ELSE 0 END AS sh1,
       CASE WHEN s.po > 0 THEN s.po - 1 ELSE 0 END AS po1,
       CASE WHEN s.re > 0 THEN s.re - 1 ELSE 0 END AS re1
  WHERE p0 > 0
  // cast spell k (0 Magic Missile, 1 Drain, 2 Shield, 3 Poison, 4 Recharge)
  UNWIND range(0, 4) AS k
  WITH best, dmg, p0, sp0, m1, b1, sh1, po1, re1, k, [53, 73, 113, 173, 229][k] AS c
  WHERE b1 <= 0 OR (m1 >= c AND (k <> 2 OR sh1 = 0) AND (k <> 3 OR po1 = 0) AND (k <> 4 OR re1 = 0))
  WITH best, dmg, b1, sp0, c,
       p0 + CASE k WHEN 1 THEN 2 ELSE 0 END AS p2, m1 - c AS m2,
       b1 - CASE k WHEN 0 THEN 4 WHEN 1 THEN 2 ELSE 0 END AS b2,
       CASE k WHEN 2 THEN 6 ELSE sh1 END AS sh2,
       CASE k WHEN 3 THEN 6 ELSE po1 END AS po2,
       CASE k WHEN 4 THEN 5 ELSE re1 END AS re2
  // boss turn: effects apply, timers tick, the boss attacks
  WITH best, b1, sp0, sp0 + c AS sp2, b2, p2,
       b2 - CASE WHEN po2 > 0 THEN 3 ELSE 0 END AS b3,
       p2 - CASE WHEN sh2 > 0 AND dmg > 8 THEN dmg - 7 WHEN sh2 > 0 THEN 1 ELSE dmg END AS p3,
       m2 + CASE WHEN re2 > 0 THEN 101 ELSE 0 END AS m3,
       CASE WHEN sh2 > 0 THEN sh2 - 1 ELSE 0 END AS sh3,
       CASE WHEN po2 > 0 THEN po2 - 1 ELSE 0 END AS po3,
       CASE WHEN re2 > 0 THEN re2 - 1 ELSE 0 END AS re3
  WITH best, CASE WHEN b1 <= 0 THEN sp0 WHEN b2 <= 0 OR b3 <= 0 THEN sp2 END AS win,
       CASE WHEN b1 > 0 AND b2 > 0 AND b3 > 0 AND p3 > 0 THEN [p3, m3, b3, sh3, po3, re3] END AS next, sp2
  WITH best, collect(win) AS wins, collect(CASE WHEN next IS NOT NULL THEN next + [sp2] END) AS nexts
  LET v = coll.min(wins + [best.v])
  SET best.v = v
  WITH v, nexts
  UNWIND nexts AS n
  WITH v, n[0..6] AS key, min(n[6]) AS spent
  WHERE spent < v
  CREATE (:S {h: 0, r: r + 1, php: key[0], mana: key[1], bhp: key[2], sh: key[3], po: key[4], re: key[5], spent: spent})
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

MATCH (b:Best {h: 0})
RETURN CASE WHEN b.v < 1_000_000_000 THEN b.v END AS part1;

// part 2: rounds of (player turn, boss turn); round r expands the states of round r, keeps the cheapest
// spend per state for round r + 1 and lowers the best win; states already as costly as the best win are dropped
CYPHER 25
UNWIND range(0, 1_000_000) AS r
CALL (r) {
  MATCH (best:Best {h: 1})
  OPTIONAL MATCH (s:S {h: 1, r: r}) WHERE s.spent < best.v
  WITH best, collect(s) AS ss
  WITH best, ss, CASE size(ss) WHEN 0 THEN 1 / 0 ELSE 0 END AS go
  LET boss = [x IN split($data, '\n') WHERE trim(x) <> '' | toInteger(trim(split(x, ':')[1]))]
  UNWIND ss AS s
  // player turn: (hard mode: lose 1 hit point), effects apply, timers tick
  WITH best, boss[1] AS dmg, s.php - 1 AS p0, s.spent AS sp0,
       s.mana + CASE WHEN s.re > 0 THEN 101 ELSE 0 END AS m1,
       s.bhp - CASE WHEN s.po > 0 THEN 3 ELSE 0 END AS b1,
       CASE WHEN s.sh > 0 THEN s.sh - 1 ELSE 0 END AS sh1,
       CASE WHEN s.po > 0 THEN s.po - 1 ELSE 0 END AS po1,
       CASE WHEN s.re > 0 THEN s.re - 1 ELSE 0 END AS re1
  WHERE p0 > 0
  // cast spell k (0 Magic Missile, 1 Drain, 2 Shield, 3 Poison, 4 Recharge)
  UNWIND range(0, 4) AS k
  WITH best, dmg, p0, sp0, m1, b1, sh1, po1, re1, k, [53, 73, 113, 173, 229][k] AS c
  WHERE b1 <= 0 OR (m1 >= c AND (k <> 2 OR sh1 = 0) AND (k <> 3 OR po1 = 0) AND (k <> 4 OR re1 = 0))
  WITH best, dmg, b1, sp0, c,
       p0 + CASE k WHEN 1 THEN 2 ELSE 0 END AS p2, m1 - c AS m2,
       b1 - CASE k WHEN 0 THEN 4 WHEN 1 THEN 2 ELSE 0 END AS b2,
       CASE k WHEN 2 THEN 6 ELSE sh1 END AS sh2,
       CASE k WHEN 3 THEN 6 ELSE po1 END AS po2,
       CASE k WHEN 4 THEN 5 ELSE re1 END AS re2
  // boss turn: effects apply, timers tick, the boss attacks
  WITH best, b1, sp0, sp0 + c AS sp2, b2, p2,
       b2 - CASE WHEN po2 > 0 THEN 3 ELSE 0 END AS b3,
       p2 - CASE WHEN sh2 > 0 AND dmg > 8 THEN dmg - 7 WHEN sh2 > 0 THEN 1 ELSE dmg END AS p3,
       m2 + CASE WHEN re2 > 0 THEN 101 ELSE 0 END AS m3,
       CASE WHEN sh2 > 0 THEN sh2 - 1 ELSE 0 END AS sh3,
       CASE WHEN po2 > 0 THEN po2 - 1 ELSE 0 END AS po3,
       CASE WHEN re2 > 0 THEN re2 - 1 ELSE 0 END AS re3
  WITH best, CASE WHEN b1 <= 0 THEN sp0 WHEN b2 <= 0 OR b3 <= 0 THEN sp2 END AS win,
       CASE WHEN b1 > 0 AND b2 > 0 AND b3 > 0 AND p3 > 0 THEN [p3, m3, b3, sh3, po3, re3] END AS next, sp2
  WITH best, collect(win) AS wins, collect(CASE WHEN next IS NOT NULL THEN next + [sp2] END) AS nexts
  LET v = coll.min(wins + [best.v])
  SET best.v = v
  WITH v, nexts
  UNWIND nexts AS n
  WITH v, n[0..6] AS key, min(n[6]) AS spent
  WHERE spent < v
  CREATE (:S {h: 1, r: r + 1, php: key[0], mana: key[1], bhp: key[2], sh: key[3], po: key[4], re: key[5], spent: spent})
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK;

MATCH (b:Best {h: 1})
RETURN CASE WHEN b.v < 1_000_000_000 THEN b.v END AS part2;
