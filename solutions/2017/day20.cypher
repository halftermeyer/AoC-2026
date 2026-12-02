// Advent of Code 2017 - Day 20: Particle Swarm
// https://adventofcode.com/2017/day/20
// CS: Closed-form kinematics | Graph: none
// After t ticks a coordinate is p + v*t + a*t*(t+1)/2; part 1 takes the particle nearest to the origin at a
// large t (acceleration first, then velocity, then position decide, as in the long run).

CYPHER 25
LET ps = [l IN split($data, '\n') WHERE trim(l) <> '' |
  [x IN split(replace(replace(replace(replace(replace(l, ' ', ''), 'p=<', ''), '>,v=<', ','), '>,a=<', ','), '>', ''), ',')
   | toInteger(x)]]
LET t = 100000
LET dist = [p IN ps | reduce(d = 0, k IN range(0, 2) | d + abs(p[k] + p[k + 3] * t + p[k + 6] * t * (t + 1) / 2))]
LET part1 = coll.indexOf(dist, coll.min(dist))
// Part 2: two particles meet at tick t when, on every axis, da t^2 + (2 dv + da) t + 2 dp = 0. Candidate ticks
// are 0 and the non-negative integer roots of each axis' equation; the pair's first collision is the smallest
// candidate solving all three. Collisions are then replayed in tick order: at each tick, the particles in a
// collision whose two particles are both still alive are removed.
LET n = size(ps)
LET hits = coll.flatten([i IN range(0, n - 2) |
  [j IN range(i + 1, n - 1) |
    head([q IN [[k IN range(0, 2) | [ps[i][k + 6] - ps[j][k + 6], 2 * (ps[i][k + 3] - ps[j][k + 3]) + ps[i][k + 6] - ps[j][k + 6],
                                     2 * (ps[i][k] - ps[j][k])]]] |
      [coll.min([tk IN [0] + coll.flatten([e IN q |
          CASE WHEN e[0] = 0 THEN
            CASE WHEN e[1] = 0 THEN [] WHEN e[2] % CASE e[1] WHEN 0 THEN 1 ELSE e[1] END = 0 THEN [-e[2] / e[1]] ELSE [] END
          ELSE head([dd IN [e[1] * e[1] - 4 * e[0] * e[2]] |
            CASE WHEN dd < 0 THEN [] ELSE head([sq IN [toInteger(round(sqrt(dd)))] |
              CASE WHEN sq * sq <> dd THEN []
                ELSE [x IN [-e[1] + sq, -e[1] - sq] WHERE x % (2 * e[0]) = 0 | x / (2 * e[0])] END]) END]) END], 1)
        WHERE tk >= 0 AND all(e IN q WHERE e[0] * tk * tk + e[1] * tk + e[2] = 0)]), i, j]])]
  ], 1)
LET events = [h IN hits WHERE h[0] IS NOT NULL]
LET dead = reduce(dd = [], tk IN coll.sort(coll.distinct([e IN events | e[0]])) |
  dd + coll.distinct(coll.flatten([e IN events WHERE e[0] = tk AND NOT e[1] IN dd AND NOT e[2] IN dd | [e[1], e[2]]], 1)))
LET part2 = n - size(dead)
RETURN part1, part2;
