# Relate 1.4.0 repros

Each `.cypher` file is self-contained (synthetic data, no puzzle input). Run on both engines:

    uv run python run_native.py r1.cypher        # native (Python wheel)
    node run_wasm.mjs r1.cypher                  # browser build (@relate/relate-wasm 1.4.0) under Node

`watch.sh LIMIT_MB SECONDS cmd…` kills a run that passes a RAM or time limit (used for r3).

- r1: WASM stack overflow on a `->*` walk followed by one hop (native fine)
- r2: `NEXT` hits the 256 MB single-value limit where `WITH` passes (native)
- r3: `SHORTEST 1` over `(()-[:E]->(x))+` (named inner node) is exponential in time and memory
