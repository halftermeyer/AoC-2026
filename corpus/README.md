# Cypher test corpus: Relate and Neo4j

Executable versions of everything we hit while solving Advent of Code in pure Cypher on
[Relate](https://relatedb.ai), and every solved day as a differential test. Every test runs on **Relate native**
(Python wheel), **Relate WASM** (the browser build, under Node) and **Neo4j**, whose results are the reference.

For the **Relate team**: each finding of [the report](../relate-feedback/FEEDBACK-2015-2023.md) is a case that fails
today and passes once fixed. For the **Cypher team**: cases owned by `cypher` behave the same on both engines; they are
language, spec or documentation asks.

## Run it

```bash
uv run corpus/run.py cases                 # every finding case on Relate native + WASM
uv run corpus/run.py cases 4.5 5.5         # cases whose id starts with these
uv run corpus/run.py cases --engines neo4j # the same cases on Neo4j
uv run corpus/run.py aoc 2019 2020/23      # AoC days on your inputs, against your accepted answers
```

Options: `--engines native,wasm,neo4j` (default `native,wasm`), `--mem 1500` (MB, per run), `--timeout 300` (s).
It prints one verdict per engine and writes nothing.

From the **zip** (the page's footer link), run `corpus/setup.sh` once (Python 3.11+, Node 18+): it installs the Relate
wheel for your platform in `.venv-corpus/` and downloads the WASM package; then use `.venv-corpus/bin/python
corpus/run.py` instead of `uv run corpus/run.py`. In the **AoC-2026 repo**, `tools/setup.sh` and
`python3 tools/build_web.py` already provide both.
- **Neo4j** (optional): a **scratch database**, which the runner empties before every run. Set `NEO4J_URL`
  (e.g. `http://localhost:7474`), `NEO4J_USER`, `NEO4J_PASSWORD`, `NEO4J_DB` in `.env` or the environment. It uses
  the Query API (Neo4j 5.19+; CYPHER 25 needs 2025.06+).

## Verdicts

| verdict | meaning |
|---|---|
| PASS | the expected rows (or error), within the case's time / memory budget |
| FAIL | other rows, or no error where one is expected |
| ERROR | an error where rows are expected |
| SLOW / MEM | over the case's `max_seconds` / `max_mb` |
| TIMEOUT / MEM | killed by the runner's limits |
| RAN | the case has no expectation yet: its rows are printed |

## A case

One TOML file in `cases/`, self-contained: the expected rows come from Neo4j 2026.10.2, or are the correct value
when Neo4j lacks the feature too.

```toml
id = "1.1-create-merge-1024"          # starts with the report's item number
title = "CREATE then MERGE in one statement duplicates nodes past 1,024 rows"
report = "../relate-feedback/FEEDBACK-2015-2023.md#..."
owner = "relate"                       # relate | cypher | both
kind = "result"                        # result | error | perf | memory | limit | parser | missing
setup = ["UNWIND range(0, 1024) AS x CREATE (e:P {x: x, y: 0}) MERGE (m:P {x: e.x + 1, y: 0})"]
query = "MATCH (p:P) RETURN count(*) AS c, count(DISTINCT p.x) AS d"   # its rows are compared
params = {}

[expect]          # rows = [...] | error = "substring", and optionally max_seconds = 5 / max_mb = 400
rows = [{c = 1026, d = 1026}]

[known]           # what the current Relate (relate = its version) does; run.py flags any change
relate = "1.6.0"
native = "FAIL"
wasm = "FAIL"

[known_150]       # what Relate 1.5.0 did, kept when the baseline moved
native = "FAIL"
wasm = "FAIL"
note = "1027 nodes for 1026 distinct x"
```

Rows are compared as a multiset (`ordered = true` to compare in order); numbers compare by value.
`owner = "cypher"` marks behaviour that is the same on Relate and Neo4j: a language, spec or docs ask.

## AoC days

Every solved day is a test: [`solutions/<year>/dayNN.cypher`](../solutions), run exactly like the app (same
statements, `$data`, header parameters). Its data is **your own puzzle input** and its expectation **the answers
adventofcode.com accepted from you**, read from the puzzle pages. Advent of Code asks people not to publish inputs,
so neither is in this corpus: `aoc` reads `inputs/<year>/dayNN.txt` and `inputs/<year>/answers.json`, and fetches
the missing ones with your session cookie (`AOC_SESSION` in `.env`; `--inputs DIR` for another folder). It prints
verdicts, times and memory, never input or answer values. Days you haven't solved on adventofcode.com are skipped.

These runs are where Relate's limits show: the examples are tiny, real inputs are not. The 2015-2025 days cover
graph walks, fixed-point loops, large `reduce` state machines (an Intcode computer), QPPs and batched writes.

**A private, complete copy.** `python3 tools/build_private_corpus.py` (in the AoC-2026 repo) writes
`private/cypher-corpus-full.zip`: this corpus plus the owner's inputs and accepted answers for every solved day, so
`aoc` runs everything at full size with no AoC account. `private/` is gitignored; share that file privately only.
