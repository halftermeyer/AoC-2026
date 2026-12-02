// Repro 1: WASM stack overflow when a ->* walk is followed by one more hop (chain of N = 480 nodes)
UNWIND range(0, 480) AS i CREATE (:C {i: i});
MATCH (a:C), (b:C {i: a.i + 1}) CREATE (a)-[:NEXT]->(b);
MATCH (z:C {i: 480}) CREATE (z)-[:END]->(:X);
// walk alone: fine at any length up to the cap
MATCH (:C {i: 0})-[:NEXT]->*(b:C) RETURN max(b.i) AS walk_only;
// same walk + one hop after it: traps in WASM (Node 26: from N = 421; Chrome traps sooner, around 250 in my Day 9), fine natively
MATCH (:C {i: 0})-[:NEXT]->*(:C)-[:END]->(x) RETURN count(x) AS walk_then_hop;
