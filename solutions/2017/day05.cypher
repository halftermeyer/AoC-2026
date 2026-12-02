// Advent of Code 2017 - Day 5: A Maze of Twisty Trampolines, All Alike  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2017/day/5
// AoC 2017 Day 5: Twisty Trampolines
// CS: Jump list VM | Graph: none
// Part 2 (new, not in the original): ~25M jumps is too many for one reduce step per jump. Cells whose offset
// is 2 or 3 stay in {2,3} forever (3 -> 2 -> 3), and they settle from the front. So the settled prefix is kept
// as k-bit chunks (bit = offset is 3) and crossed one chunk at a time with a precomputed table
// (chunk state, entry offset) -> (new state, exit offset, jumps); the unsettled tail is simulated jump by jump.
// @params {k: 10}
// @example-params {k: 2}

CYPHER 25
LET offsets = [l IN split($data, '\n') WHERE size(l) > 0 | toInteger(l)]
LET n = size(offsets)

LET result = reduce(s={pos:0, steps:0, jumps:offsets}, _ IN range(1, 500000) |
  CASE WHEN s.pos < 0 OR s.pos >= n THEN s ELSE
    head([cur IN [s.jumps[s.pos]] |
      {pos: s.pos + cur, steps: s.steps + 1,
       jumps: s.jumps[0..s.pos] + [cur + 1] + s.jumps[s.pos+1..]}
    ]) END
)

RETURN result.steps AS part1;

// Part 2
CYPHER 25
LET offsets = [l IN split($data, '\n') WHERE size(l) > 0 | toInteger(l)]
LET n = size(offsets)
LET K = $k
LET p2 = [i IN range(0, K) | toInteger(2 ^ i)]
LET M = p2[K]
// T[state * K + entry] = new state + M * exit offset (0..2 into the next chunk) + 4 * M * jumps
LET T = [idx IN range(0, M * K - 1) |
  reduce(r = null, f IN [reduce(r = {s: idx / K, p: idx % K, st: 0}, _ IN range(1, (K + 1) / 2) |
      CASE WHEN r.p >= K THEN r ELSE
        reduce(t = null, b IN [(r.s / p2[r.p]) % 2] | {s: r.s + (1 - 2 * b) * p2[r.p], p: r.p + 2 + b, st: r.st + 1})
      END)] | f.s + M * (f.p - K) + 4 * M * f.st)]
LET res = reduce(s = {pos: 0, steps: 0, chunks: [], tail: offsets}, blk IN range(1, 3000) |
  CASE WHEN s.pos < 0 OR s.pos >= n THEN s ELSE
  reduce(s2 = s, _ IN range(1, 1000) |
    CASE WHEN s2.pos < 0 OR s2.pos >= n THEN s2 ELSE
    reduce(r = null, P IN [size(s2.chunks) * K] |
      CASE WHEN s2.pos < P THEN
        // cross the settled prefix from chunk c to its end: es = entry offset of each chunk
        reduce(r2 = null, c IN [s2.pos / K] |
          reduce(r3 = null, es IN [reduce(es = toString(s2.pos % K), i IN range(c, size(s2.chunks) - 2) |
              es + toString((T[s2.chunks[i] * K + toInteger(right(es, 1))] / M) % 4))] |
            reduce(r4 = null, nt IN [[j IN range(0, size(es) - 1) | T[s2.chunks[c + j] * K + toInteger(substring(es, j, 1))]]] |
              {pos: P + (last(nt) / M) % 4,
               steps: s2.steps + reduce(a = 0, x IN nt | a + x / (4 * M)),
               chunks: s2.chunks[0..c] + [x IN nt | x % M],
               tail: s2.tail})))
      ELSE
        // one jump in the tail; settle its first k cells into a chunk once they are all 2 or 3
        reduce(r2 = null, i IN [s2.pos - P] |
          reduce(r3 = null, v IN [s2.tail[i]] |
            reduce(r4 = null, nt IN [s2.tail[0..i] + [CASE WHEN v >= 3 THEN v - 1 ELSE v + 1 END] + s2.tail[i + 1..]] |
              CASE WHEN size(nt) >= K AND all(x IN nt[0..K] WHERE x = 2 OR x = 3) THEN
                {pos: s2.pos + v, steps: s2.steps + 1,
                 chunks: s2.chunks + [reduce(a = 0, j IN range(0, K - 1) | a + (nt[j] - 2) * p2[j])], tail: nt[K..]}
              ELSE {pos: s2.pos + v, steps: s2.steps + 1, chunks: s2.chunks, tail: nt} END)))
      END)
    END)
  END)
RETURN res.steps AS part2;
