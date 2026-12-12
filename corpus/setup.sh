#!/usr/bin/env bash
# Set up the corpus outside the AoC-2026 repo: a Python venv with the Relate wheel for this platform (.venv-corpus/)
# and the Relate WASM package (corpus/engines/relate-wasm/). Then: .venv-corpus/bin/python corpus/run.py cases
# Inside the repo, `uv run corpus/run.py` needs none of this (tools/setup.sh). RELATE_VERSION=x.y.z to pick a version.
set -euo pipefail
cd "$(dirname "$0")/.."
VER="${RELATE_VERSION:-1.6.0}"
BASE="https://github.com/relatedb/relate/releases/download/v${VER}"
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)  WHL="relate_db-${VER}-cp39-abi3-macosx_11_0_arm64.whl" ;;
  Darwin-x86_64) WHL="relate_db-${VER}-cp39-abi3-macosx_10_12_x86_64.whl" ;;
  Linux-x86_64)  WHL="relate_db-${VER}-cp39-abi3-manylinux2014_x86_64.manylinux_2_17_x86_64.whl" ;;
  Linux-aarch64) WHL="relate_db-${VER}-cp39-abi3-manylinux2014_aarch64.manylinux_2_17_aarch64.whl" ;;
  *) echo "no Relate wheel for $(uname -s)-$(uname -m)"; exit 1 ;;
esac
PY=""
for c in python3.14 python3.13 python3.12 python3.11 python3; do
  if command -v "$c" >/dev/null && "$c" -c 'import sys; sys.exit(sys.version_info < (3, 11))'; then PY="$c"; break; fi
done
rm -rf .venv-corpus
if [ -n "$PY" ]; then
  "$PY" -m venv .venv-corpus
  .venv-corpus/bin/pip install --quiet "${BASE}/${WHL}"
elif command -v uv >/dev/null; then  # uv brings its own Python
  uv venv --quiet --python 3.12 .venv-corpus
  uv pip install --quiet --python .venv-corpus/bin/python "${BASE}/${WHL}"
else
  echo "needs Python 3.11+ (or uv)"; exit 1
fi
.venv-corpus/bin/python -c "import relate; print('relate', relate.__version__)"
python3 corpus/engines/fetch_wasm.py "$VER"
echo "ready: .venv-corpus/bin/python corpus/run.py cases"
