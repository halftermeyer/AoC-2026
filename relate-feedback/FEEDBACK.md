# Feedback on Relate 1.4.0: Advent of Code in pure Cypher (CLI, Python and WASM)

## Re-test on 1.5.0

Native (Python wheel) and WASM (`@relate/relate-wasm` 1.5.0 under Node 26):

| | 1.5.0 |
|---|---|
| All 12 days of AoC 2025 + 2026 days 1–2, vs my accepted answers | ✅ all OK on both engines |
| Issue 3: `SHORTEST 1` over `(()-[:E]->(x))+` | ✅ fixed (instant even on a 2^200-path DAG) |
| Issue 1: WASM stack overflow on `->*` + one hop | ❌ unchanged |
| Issue 2: `NEXT` 256 MB single-value limit (native) | ❌ unchanged (WASM passes) |

New since 1.4.0:

- `MATCH REPEATABLE ELEMENTS p = SHORTEST 1 (s)-[:NEXT]->{1,100}(e) WHERE <path predicate>` returns no row on a
  6-node ring, while the same pattern without `SHORTEST` and `min(length(p))` finds the answer (16). The `WHERE`
  seems to apply after the shortest path is picked, not during the search. **Checked since: Neo4j 2026.10.2 also
  returns no row** (the `WHERE` filters after the shortest path is picked), so this is a docs item, not a Relate bug.
- `RELATE_MAX_TRAVERSAL_DEPTH` stops at 2000 and can't be set in WASM: AoC 2026 day 2 as a walk needs ~3,500 hops.
  Not blocking (`reduce` does it).

Corrections to the wishes below: the APOC / Cypher 25 wish is covered by your mapping, and I could not reproduce
any `CALL IN TRANSACTIONS` row budget (1M one-row transactions run fine). The only CiTX message to improve is
`syntax error: WriteBeforeCallInTransactions: a write cannot precede CALL IN TRANSACTIONS`:

```cypher
CREATE (:Seed {v: 0})
WITH 1 AS one
CALL () { MATCH (s:Seed) SET s.v = s.v + 1 } IN TRANSACTIONS OF 1 ROW
```

It is not a syntax error and doesn't say what to do: naming the writing clause and suggesting "run it as a
separate statement first, or move it inside the subquery" would help.

---

Context: I ported my 12 Advent of Code 2025 solutions (pure Cypher, written for Neo4j 5) to Relate, and built a
static page that runs them in the browser with `@relate/relate-wasm`: https://halftermeyer.github.io/AoC-2026/.
I'm doing 2026 on it now.

## What worked well

- The same Cypher runs in the CLI, in Python and in the browser. All 12 days match my accepted answers on both the
  native and WASM engines.
- Porting from Neo4j was mostly painless: the changes were small.
- The WASM package drops straight into a GitHub Pages site with no server: a module worker and
  `RelateDb.execute()` were enough.
- The numeric semantics match Neo4j. A float difference I suspected turned out to be an `ORDER BY` tie, and both
  engines return identical bits for the same input order.
- `CALL { … } IN TRANSACTIONS OF 1 ROW ON ERROR BREAK` works as a fixed-point loop.

## Issues

The repros use synthetic data and are self-contained. Full files: `r1.cypher`, `r2.cypher`, `r3.cypher`, with
`run_native.py` (Python wheel) and `run_wasm.mjs` (`@relate/relate-wasm` 1.4.0 under Node).

### 1. WASM stack overflow when a `->*` walk is followed by one more hop

The walk alone is fine up to the 500-hop cap. Adding a single hop after it traps with "Maximum call stack size
exceeded" from about 420 hops under Node 26, and from about 250 in Chrome. Native is fine.

```cypher
UNWIND range(0, 480) AS i CREATE (:C {i: i});
MATCH (a:C), (b:C {i: a.i + 1}) CREATE (a)-[:NEXT]->(b);
MATCH (z:C {i: 480}) CREATE (z)-[:END]->(:X);
MATCH (:C {i: 0})-[:NEXT]->*(b:C) RETURN max(b.i);                     // ok
MATCH (:C {i: 0})-[:NEXT]->*(:C)-[:END]->(x) RETURN count(x);          // WASM: trap
```

### 2. `NEXT` hits the 256 MB single-value limit where `WITH` passes

It looks like `NEXT` pipes its rows as one value holding full node copies. With 250k rows of 2 nodes, 3 small
integer properties per node are enough; with 1 property it passes. This is on native; the WASM build passes this
case.

```cypher
UNWIND range(1, 500) AS i CREATE (:P {i: i, x: i % 37, y: i % 53});
MATCH (a:P), (c:P) WITH a, c RETURN count(*);                // ok
MATCH (a:P), (c:P) RETURN a, c NEXT RETURN count(*);         // DataError: single value of 256 MB
```

### 3. `SHORTEST 1` over a quantified pattern with a named inner node is exponential in time and memory

`(()-[:E]->())+` is instant; `(()-[:E]->(x))+` is not, even with no filter at all. Naming the node is exactly what
an inline filter `(x WHERE …)` requires.

On a ladder DAG of 2 nodes per layer, peak RSS goes from 153 MB (32 nodes) to 468 MB (36 nodes), then above
1.5 GB (40 nodes, stopped by a watchdog). On a real ~600-node DAG, the process was killed for running out of memory.

```cypher
UNWIND range(0, 16) AS l UNWIND [0, 1] AS j CREATE (:N {l: l, j: j});
MATCH (a:N), (b:N {l: a.l + 1}) CREATE (a)-[:E]->(b);
MATCH (s:N {l: 0, j: 0}), (t:N {l: 16, j: 0}) CREATE (:S)-[:E]->(s), (t)-[:E]->(:T);
MATCH (s:S), (t:T) MATCH p = SHORTEST 1 (s)(()-[:E]->())+(t) RETURN length(p);   // instant
MATCH (s:S), (t:T) MATCH p = SHORTEST 1 (s)(()-[:E]->(x))+(t) RETURN length(p);  // ~0.5 s, ~470 MB
```

## Wishes

- A way to raise `RELATE_MAX_TRAVERSAL_DEPTH` in WASM (it's an env var on native only).
- Clearer error messages, or docs, for the `CALL IN TRANSACTIONS` row budget and `WriteBeforeCallInTransactions`.
- Large integers in the WASM JSON envelope: I needed a custom JSON reviver to keep 64-bit results exact in JS.
- APOC-style helpers for common needs, or a list of the Cypher 25 features that are supported and not supported.
