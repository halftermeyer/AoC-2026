// Advent of Code 2023 - Day 25: Snowverload  (part 1 only: part 2 is the free 50th star)
// https://adventofcode.com/2023/day/25
// No GDS (no min-cut / WCC). Components are indexed and the wiring kept as adjacency lists. From $k sources spread
// over the nodes, a level-by-level BFS builds a shortest-path tree; every tree edge (parent(v), v) is used by the
// paths to the subtree of v, so it scores the subtree's size. Summed over the sources, the three wires of the cut
// carry the paths between the two halves and score highest. The three are removed and a last BFS from node 0
// measures its group; the answer is size * (n - size).
// @params {k: 20}
// @example-params {k: 20}

CYPHER 25
LET pairs = coll.flatten([l IN split($data, '\n') | [r IN split(split(l, ': ')[1], ' ') | [split(l, ': ')[0], r]]])
LET names = coll.distinct(coll.flatten(pairs))
UNWIND pairs AS p
LET a = coll.indexOf(names, p[0]), b = coll.indexOf(names, p[1])
UNWIND [[a, b], [b, a]] AS e
WITH names, e[0] AS v, collect(e[1]) AS nb
ORDER BY v
WITH size(names) AS n, collect(nb) AS adj
// BFS from source s: dep[v] = depth (-1 unseen), par[v] = BFS parent
UNWIND range(0, n - 1, coll.max([1, n / $k])) AS s
LET bfs = reduce(st = {dep: [i IN range(0, n - 1) | CASE WHEN i = s THEN 0 ELSE -1 END],
                       par: [i IN range(0, n - 1) | -1], l: 0, more: true}, it IN range(1, n) |
  CASE WHEN NOT st.more THEN st ELSE
  reduce(nx = null, np IN [[i IN range(0, n - 1) | CASE WHEN st.dep[i] >= 0 THEN st.par[i]
                                                    ELSE coalesce([u IN adj[i] WHERE st.dep[u] = st.l][0], -1) END]] |
    {par: np,
     dep: [i IN range(0, n - 1) | CASE WHEN st.dep[i] < 0 AND np[i] >= 0 THEN st.l + 1 ELSE st.dep[i] END],
     l: st.l + 1,
     more: any(i IN range(0, n - 1) WHERE st.dep[i] < 0 AND np[i] >= 0)}) END)
// subtree sizes, deepest level first
LET sz = reduce(sz = [i IN range(0, n - 1) | 0], l IN range(bfs.l, 0, -1) |
  [v IN range(0, n - 1) | CASE WHEN bfs.dep[v] = l
                               THEN 1 + reduce(t = 0, u IN adj[v] | t + CASE WHEN bfs.par[u] = v AND bfs.dep[u] = l + 1 THEN sz[u] ELSE 0 END)
                               ELSE sz[v] END])
WITH n, adj, collect([v IN range(0, n - 1) WHERE v <> s AND bfs.dep[v] >= 0 |
                       [coll.min([v, bfs.par[v]]) * n + coll.max([v, bfs.par[v]]), sz[v]]]) AS scored
// the per-wire grouping runs in a subquery so its rows do not carry the adjacency lists
CALL (scored) {
  UNWIND coll.flatten(scored) AS edge
  WITH edge[0] AS key, sum(edge[1]) AS score
  ORDER BY score DESC
  LIMIT 3
  RETURN collect(key) AS cut
}
// BFS from node 0 without the cut wires
LET seen = reduce(st = {seen: [i IN range(0, n - 1) | i = 0], more: true}, it IN range(1, n) |
  CASE WHEN NOT st.more THEN st ELSE
  reduce(nx = null, ns IN [[i IN range(0, n - 1) | st.seen[i] OR
                             any(u IN adj[i] WHERE st.seen[u] AND NOT (coll.min([u, i]) * n + coll.max([u, i])) IN cut)]] |
    {seen: ns, more: size([x IN ns WHERE x]) > size([x IN st.seen WHERE x])}) END).seen
LET c = size([x IN seen WHERE x])
RETURN c * (n - c) AS part1;
