// Advent of Code 2025 - Day 10  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/10

CYPHER 25
LET targets_string = [l IN split($data, '\n') | split(l, " ")[0]]
LET targets_t = [t In targets_string | [ix IN range(0, size(t)-1) | split(t,'')[ix]='#'][1..-1]]

LET buttons_string = [l IN split($data, '\n') | [b IN split(l, " ")[1..-1] | split(substring(b,1, size(b)-2),',')]]
LET buttons_t = [machine IN buttons_string | [b IN machine| [ix IN b | toInteger(ix)]]]

LET joltages_string = [l IN split($data, '\n') | split(l, " ")[-1]]
LET joltages_t = [jt IN [jt IN [jt In joltages_string | substring(jt,1, size(jt)-2)] | split(jt, ',')] | [j IN jt | toInteger(j)]]

LET machines = [ix IN range (0, size(targets_t)-1) |
    {
      target: targets_t[ix],
      buttons: buttons_t[ix],
      joltages: joltages_t[ix]
    }]

UNWIND machines AS machine
CALL (machine) {
  CREATE (m:Machine)
    SET
      m.target = machine.target,
      m.joltages = machine.joltages
  UNWIND range(0, size(machine.buttons) - 1) AS b_ix
  CREATE (m)-[:BUTTON {ixs: machine.buttons[b_ix], button_ix: b_ix}]->(m)
};

CYPHER 25
MATCH (m:Machine WHERE m.num_actions IS NULL)
CALL (m) {
  MATCH path = SHORTEST 1 (m)-[bs:BUTTON]->*(m
    WHERE reduce (acc = [x IN m.target | false],
      b IN bs |
        [ix IN range(0, size(acc)-1) |
            acc[ix] XOR (ix IN b.ixs)
        ]
      ) = m.target
  )
  WITH path, size(bs) AS length, m
  LIMIT 1
  SET m.num_actions = length
} IN TRANSACTIONS OF 1 ROWS

NEXT

MATCH (m)
RETURN sum(m.num_actions) AS part1;

// --- disabled: heuristic search superseded by the next statement; needs 1000 hops (over Relate's 500 default, and the browser build cannot raise it)
// CYPHER 25
// MATCH (m:Machine WHERE m.num_actions IS NULL)
// CALL (m) {
//   MATCH REPEATABLE ELEMENT path = (m)-[bs:BUTTON]->{0,1000}(m
//     WHERE reduce (acc = [x IN m.joltages | 0],
//       b IN bs |
//         [ix IN range(0, size(acc)-1) |
//             acc[ix] + CASE WHEN ix IN b.ixs THEN 1 ELSE 0 END
//         ]
//       ) = m.joltages
//   )
//   WHERE  allReduce ( acc = [x IN m.joltages | 0],
//       b IN bs |
//         [ix IN range(0, size(acc)-1) |
//             acc[ix] + CASE WHEN ix IN b.ixs THEN 1 ELSE 0 END
//         ],
//         all(ix IN range(0, size(acc)-1) WHERE acc[ix] <= m.joltages[ix])
//       )
//   WITH path, size(bs) AS length, m
//   LIMIT 1
//   SET m.num_actions_j = length
// } IN TRANSACTIONS OF 1 ROWS
// 
// NEXT
// 
// MATCH (m)
// RETURN sum(m.num_actions_j) AS part2

CYPHER 25
LET machines = [l IN split($data, '\n') WHERE size(l) > 0 |
  head([parts IN [split(l, ' ')] |
    head([joltages IN [[j IN split(substring(parts[-1], 1, size(parts[-1])-2), ',') | toInteger(j)]] |
      head([buttons IN [[b IN parts[1..-1] | [ix IN split(substring(b, 1, size(b)-2), ',') | toInteger(ix)]]] |
        head([nl IN [size(joltages)] | head([nb IN [size(buttons)] |
          {buttons: buttons, joltages: joltages, nl: nl, nb: nb,
           aug: [light IN range(0, nl-1) |
            [col IN range(0, nb) |
              CASE WHEN col < nb THEN CASE WHEN light IN buttons[col] THEN toFloat(1) ELSE toFloat(0) END
                ELSE toFloat(joltages[light]) END]
          ]}
        ])])
      ])
    ])
  ])
]
RETURN machines

NEXT

UNWIND machines AS m
CALL (m) {
  WITH m.nl AS nr, m.nb + 1 AS nc, m.nb AS nb

  // RREF via reduce — full row reduction with partial pivoting
  LET rref = reduce(
    s = {mat: m.aug, pivots: []},
    pivot_row IN range(0, nr - 1) |
    head([best_col IN [reduce(bc = -1, c IN range(0, nb - 1) |
      CASE WHEN bc >= 0 THEN bc
      WHEN any(r IN range(pivot_row, nr-1) WHERE abs(s.mat[r][c]) > 0.0001 AND NOT c IN s.pivots) THEN c
      ELSE bc END
    )] |
      CASE WHEN best_col < 0 THEN s ELSE
        head([best_row IN [reduce(br = pivot_row, r IN range(pivot_row, nr-1) |
          CASE WHEN abs(s.mat[r][best_col]) > abs(s.mat[br][best_col]) THEN r ELSE br END
        )] |
          head([swapped IN [[r IN range(0, nr-1) |
            CASE WHEN r = pivot_row THEN s.mat[best_row] WHEN r = best_row THEN s.mat[pivot_row] ELSE s.mat[r] END
          ]] |
            head([pv IN [swapped[pivot_row][best_col]] |
              head([scaled IN [[r IN range(0, nr-1) |
                CASE WHEN r = pivot_row THEN [c IN range(0, nc-1) | swapped[r][c] / pv] ELSE swapped[r] END
              ]] |
                {mat: [r IN range(0, nr-1) |
                  CASE WHEN r = pivot_row THEN scaled[r]
                  ELSE head([f IN [scaled[r][best_col]] |
                    [c IN range(0, nc-1) | scaled[r][c] - f * scaled[pivot_row][c]]
                  ]) END
                ], pivots: s.pivots + [best_col]}
              ])
            ])
          ])
        ])
      END
    ])
  )

  LET free_vars = [c IN range(0, nb-1) WHERE NOT c IN rref.pivots]
  LET nf = size(free_vars)

  // Relate port fix: a pivot value that is not an integer means no valid solution (-1 fails the >= 0
  // test); the original rounded it, which accepted impossible fractional presses on some inputs.
  LET answer = CASE nf
    WHEN 0 THEN
      head([sol IN [[c IN range(0, nb-1) |
        head([ri IN [coll.indexOf(rref.pivots, c)] |
          CASE WHEN ri >= 0 THEN head([x IN [rref.mat[ri][nc-1]] | CASE WHEN abs(x - round(x)) < 0.000001 THEN toInteger(round(x)) ELSE -1 END]) ELSE 0 END])
      ]] | reduce(s=0, v IN sol | s + v)])
    WHEN 1 THEN
      reduce(best = 99999, fv0 IN range(0, 300) |
        head([sol IN [[c IN range(0, nb-1) |
          CASE WHEN c = free_vars[0] THEN fv0
          ELSE head([ri IN [coll.indexOf(rref.pivots, c)] |
            CASE WHEN ri >= 0 THEN head([x IN [rref.mat[ri][nc-1] - rref.mat[ri][free_vars[0]] * toFloat(fv0)] | CASE WHEN abs(x - round(x)) < 0.000001 THEN toInteger(round(x)) ELSE -1 END]) ELSE 0 END]) END
        ]] | head([t IN [reduce(s2=0, v IN sol | s2+v)] |
          CASE WHEN all(v IN sol WHERE v >= 0) AND t < best THEN t ELSE best END])])
      )
    WHEN 2 THEN
      reduce(best = 99999, fv0 IN range(0, 200) |
        reduce(b2 = best, fv1 IN range(0, 200) |
          head([sol IN [[c IN range(0, nb-1) |
            CASE WHEN c = free_vars[0] THEN fv0 WHEN c = free_vars[1] THEN fv1
            ELSE head([ri IN [coll.indexOf(rref.pivots, c)] |
              CASE WHEN ri >= 0 THEN head([x IN [rref.mat[ri][nc-1] - rref.mat[ri][free_vars[0]] * toFloat(fv0) - rref.mat[ri][free_vars[1]] * toFloat(fv1)] | CASE WHEN abs(x - round(x)) < 0.000001 THEN toInteger(round(x)) ELSE -1 END]) ELSE 0 END]) END
          ]] | head([t IN [reduce(s2=0, v IN sol | s2+v)] |
            CASE WHEN all(v IN sol WHERE v >= 0) AND t < b2 THEN t ELSE b2 END])])
        )
      )
    ELSE
      reduce(best = 99999, fv0 IN range(0, 100) |
        reduce(b1 = best, fv1 IN range(0, 100) |
          reduce(b2 = b1, fv2 IN range(0, 100) |
            head([sol IN [[c IN range(0, nb-1) |
              CASE WHEN c = free_vars[0] THEN fv0 WHEN c = free_vars[1] THEN fv1 WHEN c = free_vars[2] THEN fv2
              ELSE head([ri IN [coll.indexOf(rref.pivots, c)] |
                CASE WHEN ri >= 0 THEN head([x IN [rref.mat[ri][nc-1] - rref.mat[ri][free_vars[0]] * toFloat(fv0) - rref.mat[ri][free_vars[1]] * toFloat(fv1) - rref.mat[ri][free_vars[2]] * toFloat(fv2)] | CASE WHEN abs(x - round(x)) < 0.000001 THEN toInteger(round(x)) ELSE -1 END]) ELSE 0 END]) END
            ]] | head([t IN [reduce(s2=0, v IN sol | s2+v)] |
              CASE WHEN all(v IN sol WHERE v >= 0) AND t < b2 THEN t ELSE b2 END])])
          )
        )
      )
    END

  RETURN answer
}

RETURN sum(answer) AS part2;
