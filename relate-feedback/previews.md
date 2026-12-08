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

## Syntax not found yet

| preview | tried | result |
|---|---|---|
| `coll-has` | `coll.has([1, 2, 3], 2)`, `coll.has({a: 1}, 'a')` | "unknown function coll.has()" with the preview on: another name |
| `chronological-comparisons` | `date('2026-12-06') < datetime('2026-12-07T00:00Z')` | `null` with and without the preview |
| `mixed-label-syntax` | `(n:N:M\|N)` | "cannot mix colon-conjunction with label expression symbols" even with the preview on |
| `cypher-annotations` | `/*+ hint */ RETURN 1`, `@annotation RETURN 1` | the comment is ignored either way; with the preview, `@annotation` gives "expected LeftParen": maybe `@name(...)` |

## Not relevant to Advent of Code

`graph-type-opt-props`, `graph-type-default-values`, `graph-type-implied-labels`, `graph-type-show-variants` (declared
graph schemas), `ontology`, `hybrid-search` (vector + text search), `float16-coordinate-types`, `obfuscated-literals`
(literals masked in logs), `vortex-store` (a storage format; native only).
