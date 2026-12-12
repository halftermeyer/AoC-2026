# Relate preview features: what works (Relate 1.5.0)

Turn one on with `relate.connect(path, preview="a,b")` (Python), `new RelateDb(false, "a,b")` (WASM), `--preview` or
`RELATE_PREVIEW` (CLI), or `// @preview a,b` in a solution file (the app's **Explore** mode turns them all on).
Listing them: open with an unknown name, the error names them all. 18 in 1.5.0; `vortex-store` is not in the WASM build.

Probed 2026-12-06 (native, with and without the preview, to tell "unknown function" from "not enabled").

## Work

| preview | syntax | example | used in |
|---|---|---|---|
| `local-callables` | `DEFINE FUNCTION f(a, b) { ... RETURN x AS r LIMIT 1 }` (also `DEFINE PROCEDURE`) | body = one value (LIMIT 1 or an aggregate); no recursion; scope = its statement; may call a function defined before it. Each call costs ~6 us and 2 of the 1,000,000 nested evaluations (FEEDBACK 3.11) | 2026 d2, d4, d5, d6 |
| `coll-zip` | `coll.zip(list1, list2)` | `coll.zip([1, 2, 3], ['a', 'b', 'c'])` = `[[1, 'a'], [2, 'b'], [3, 'c']]` | 2026 d7 |
| `path-construction` | `PATH[n1, r1, n2, ...]` | `MATCH (a)-[r]->(b) RETURN length(PATH[a, r, b])` = 1 (without the preview: "preview feature 'path-construction' is not enabled"); `PATH[a]` is a path of length 0. Fails if a variable named `path` is in scope (FEEDBACK 5.6) | 2026 d8 |
| `path-concatenation` | `p || q` | joins two paths when the last node of `p` is the first node of `q` (otherwise a clear error); `p + q` stays a type error; works inside `reduce` with a pattern comprehension: `head([(x)-[r]->(y) | walk || PATH[x, r, y]])` | 2026 d8 |
| `gql-stddev-aliases` | `stddev_samp(x)`, `stddev_pop(x)` | GQL names for `stDev` / `stDevP` | |
| `coll-has` | `coll.hasAnyOf(list, values)`, `coll.hasAllOf`, `coll.hasNoneOf` | `coll.hasAnyOf([1, 2, 3], [5, 2])` = true (source: ADR-0497; `coll.has` itself does not exist) | 2026 d9 |
| `mixed-label-syntax` | colon conjunction and GQL symbols mixed across label expressions of one clause | `MATCH (n:A:B)-[]-(m) WHERE m:(A&B)\|C` (inside one expression, `(n:A:B\|C)`, stays an error; source: ADR-0456) | 2026 d9 |
| `chronological-comparisons` | `a IS [NOT] BEFORE \| AFTER \| SAME INSTANT \| SAME REPRESENTATION b` | `datetime('2026-12-07T01:00+01:00') IS SAME INSTANT datetime('2026-12-07T00:00Z')` = true, `IS SAME REPRESENTATION` false (source: ADR-0467, parser is_predicate.rs) | |
| `cypher-annotations` | `@name(params)` directly before a clause, parsed and discarded | `@hint(mode: 'fast') MATCH (n) RETURN count(n)`; params are literals, two or more must be named (source: parser annotations.rs, CIP-281). Works before any clause, inside `CALL { }` and `COUNT { }`, before a `CALL ... IN TRANSACTIONS` and before `CREATE INDEX`; one annotation per clause (`@a @b` is an error); not before `ORDER BY` / `SKIP` (clear error). Without the preview: "unexpected character: @", not "preview not enabled" | 2026 d10 |

## Syntax found in Relate's design notes (2026-12-09)

The four previews above that resisted probing on 2026-12-06 are documented in the Relate repository: the ADRs in
`docs/adr/` and the parser sources (github.com/relatedb/relate). Our probes had used the wrong names or shapes.

## Relate 1.6.0 (the repo's version since 2026-12-12)

1.6.0 keeps only `local-callables`, `ontology`, `mixed-label-syntax`, `coll-zip`, `vortex-store`: the others are
hidden (not graduated), so `day08.paths` needs 1.5.0. It carries `// @relate 1.5.0`: `aoc.py` and `wasm_run.mjs`
refuse it on 1.6.0, and the app offers to switch to 1.5.0 when it is open. The table above was probed on 1.5.0.

## Not relevant to Advent of Code

`graph-type-opt-props`, `graph-type-default-values`, `graph-type-implied-labels`, `graph-type-show-variants` (declared
graph schemas), `ontology`, `hybrid-search` (vector + text search), `float16-coordinate-types`, `obfuscated-literals`
(literals masked in logs), `vortex-store` (a storage format; native only).
