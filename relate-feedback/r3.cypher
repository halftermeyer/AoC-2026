// Repro 3: SHORTEST 1 over a quantified path pattern whose inner node is NAMED, e.g. (()-[:E]->(x))+,
// takes time and memory exponential in the graph size; the same pattern with an anonymous node is instant.
// Naming it is required for an inline filter like (()-[:E]->(x WHERE x.id <> 'a'))+.
// Ladder DAG: 17 layers of 2 nodes, each linked to both nodes of the next layer (36 nodes, 2^16 paths).
// Native, Apple Silicon, peak RSS of the process: 15 layers 153 MB, 17 layers 468 MB, 19 layers > 1.5 GB
// (stopped by a watchdog). On AoC 2025 day 11 (~600 nodes) the process was killed for running out of memory.
UNWIND range(0, 16) AS l UNWIND [0, 1] AS j CREATE (:N {l: l, j: j});
MATCH (a:N), (b:N {l: a.l + 1}) CREATE (a)-[:E]->(b);
MATCH (s:N {l: 0, j: 0}), (t:N {l: 16, j: 0}) CREATE (:S)-[:E]->(s), (t)-[:E]->(:T);
// anonymous inner node: instant
MATCH (s:S), (t:T) MATCH p = SHORTEST 1 (s)(()-[:E]->())+(t) RETURN length(p) AS anonymous;
// named inner node, no filter at all: ~0.5 s and ~470 MB for 36 nodes, x4 time and x3 memory per 2 layers
MATCH (s:S), (t:T) MATCH p = SHORTEST 1 (s)(()-[:E]->(x))+(t) RETURN length(p) AS named;
