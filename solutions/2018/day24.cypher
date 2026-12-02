// Advent of Code 2018 - Day 24: Immune System Simulator 20XX
// https://adventofcode.com/2018/day/24
// CS: turn-based simulation in nested reduces + exponential / binary search | Graph: none
// Groups are indexed 0..n-1; static data in lists, the only state of a fight is the list of unit counts.
// mul[a][d] = 0 (same army or immune), 1 or 2 (weak). A round: selection order by effective power then initiative
// (key eff * 1000 + init, sorted); each attacker takes the untaken enemy with the highest
// (mul, enemy effective power, enemy initiative), as one integer key; then attacks run by decreasing initiative.
// A round that kills nobody is a stalemate (the fight would never end): it counts as a loss for the immune system.
// Part 1: boost 0. Part 2: boosts 1, 2, 4, ... until the immune system wins, then a binary search between the last
// loss and that win (for the real input, wins are monotonic in the boost once stalemates count as losses).

CYPHER 25
LET blocks = split(trim($data), '\n\n')
LET g = coll.flatten([a IN [0, 1] |
  [l IN split(trim(blocks[a]), '\n')[1..] WHERE trim(l) <> '' |
    head([w IN [split(trim(l), ' ')] |
      head([att IN [split(split(l, 'does ')[1], ' ')] |
        head([mods IN [CASE WHEN l CONTAINS '(' THEN split(split(split(l, '(')[1], ')')[0], '; ') ELSE [] END] |
          {army: a, units: toInteger(w[0]), hp: toInteger(w[4]), dmg: toInteger(att[0]), typ: att[1],
           init: toInteger(w[-1]),
           weak: coalesce(head([m IN mods WHERE m STARTS WITH 'weak to ' | split(substring(m, 8), ', ')]), []),
           imm: coalesce(head([m IN mods WHERE m STARTS WITH 'immune to ' | split(substring(m, 10), ', ')]), [])}])])])]], 1)
LET n = size(g)
LET ids = range(0, n - 1)
LET army = [x IN g | x.army]
LET hp = [x IN g | x.hp]
LET init = [x IN g | x.init]
LET units0 = [x IN g | x.units]
LET mul = [a IN ids | [d IN ids |
  CASE WHEN army[a] = army[d] OR g[a].typ IN g[d].imm THEN 0 WHEN g[a].typ IN g[d].weak THEN 2 ELSE 1 END]]
// search state: [lo (a boost that loses, or -1), hi (a boost that wins, or -1), units left at hi, part 1]
LET search = reduce(s = [-1, -1, 0, -1], step IN range(1, 100) |
  CASE WHEN s[1] >= 0 AND s[1] - s[0] = 1 THEN s ELSE
    head([b IN [CASE WHEN s[1] < 0 THEN CASE WHEN s[0] < 0 THEN 0 WHEN s[0] = 0 THEN 1 ELSE 2 * s[0] END
                ELSE (s[0] + s[1]) / 2 END] |
      head([dmg IN [[i IN ids | g[i].dmg + CASE army[i] WHEN 0 THEN b ELSE 0 END]] |
        // fight: [units, status] with status 0 running, 1 over, 2 stalemate
        head([f IN [reduce(st = [units0, 0], round IN range(1, 100000) |
          CASE WHEN st[1] <> 0 THEN st ELSE
            head([u IN [st[0]] | head([alive IN [[i IN ids WHERE u[i] > 0]] |
              CASE WHEN size(coll.distinct([i IN alive | army[i]])) < 2 THEN [u, 1] ELSE
                head([tg IN [reduce(t = [[i IN ids | -1], []],
                                    k IN reverse(coll.sort([i IN alive | u[i] * dmg[i] * 1000 + init[i]])) |
                  head([a IN [head([i IN alive WHERE u[i] * dmg[i] * 1000 + init[i] = k])] |
                    head([keys IN [[d IN alive WHERE mul[a][d] > 0 AND NOT d IN t[1] |
                                    mul[a][d] * 10000000000000 + u[d] * dmg[d] * 1000 + init[d]]] |
                      CASE WHEN size(keys) = 0 THEN t ELSE
                        head([d IN [head([d IN alive WHERE mul[a][d] > 0 AND NOT d IN t[1] AND
                                          mul[a][d] * 10000000000000 + u[d] * dmg[d] * 1000 + init[d] = coll.max(keys)])] |
                          [[i IN ids | CASE WHEN i = a THEN d ELSE t[0][i] END], t[1] + [d]]])
                      END])]))] |
                  head([r IN [reduce(at = [u, 0], a IN reverse(coll.sort([i IN alive | init[i]])) |
                    head([ai IN [head([i IN alive WHERE init[i] = a])] |
                      CASE WHEN at[0][ai] <= 0 OR tg[0][ai] < 0 THEN at ELSE
                        head([d IN [tg[0][ai]] |
                          head([kill IN [coll.min([at[0][d], at[0][ai] * dmg[ai] * mul[ai][d] / hp[d]])] |
                            [[i IN ids | CASE WHEN i = d THEN at[0][i] - kill ELSE at[0][i] END], at[1] + kill]])])
                      END]))] |
                    [r[0], CASE WHEN r[1] = 0 THEN 2 ELSE 0 END]])])
              END])])
          END)] |
          head([won IN [f[1] = 1 AND all(i IN ids WHERE f[0][i] = 0 OR army[i] = 0)] |
            head([left IN [reduce(t = 0, x IN f[0] | t + x)] |
              [CASE WHEN won THEN s[0] ELSE b END,
               CASE WHEN won THEN b ELSE s[1] END,
               CASE WHEN won THEN left ELSE s[2] END,
               CASE WHEN b = 0 THEN left ELSE s[3] END]])])])])])
  END)
RETURN search[3] AS part1, search[2] AS part2;
