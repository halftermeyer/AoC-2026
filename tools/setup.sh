#!/usr/bin/env bash
# Install (or update) Relate for this repo: CLI in ~/.local/bin, Python wheel in vendor/, the
# Claude Code skill, and the uv environment. Re-run with RELATE_VERSION=x.y.z to upgrade.
# Uses GitHub releases (relatedb.ai/install.sh works too, when reachable).
set -euo pipefail
VER="${RELATE_VERSION:-1.6.0}"
BASE="https://github.com/relatedb/relate/releases/download/v${VER}"
cd "$(dirname "$0")/.."

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)  CLI=relate-darwin-arm64; WHL="relate_db-${VER}-cp39-abi3-macosx_11_0_arm64.whl" ;;
  Darwin-x86_64) CLI=relate-darwin-amd64; WHL="relate_db-${VER}-cp39-abi3-macosx_10_12_x86_64.whl" ;;
  Linux-x86_64)  CLI=relate-linux-amd64;  WHL="relate_db-${VER}-cp39-abi3-manylinux2014_x86_64.manylinux_2_17_x86_64.whl" ;;
  Linux-aarch64) CLI=relate-linux-arm64;  WHL="relate_db-${VER}-cp39-abi3-manylinux2014_aarch64.manylinux_2_17_aarch64.whl" ;;
  *) echo "unsupported platform"; exit 1 ;;
esac

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
if ! command -v relate >/dev/null || [[ "$(relate --version | head -1)" != "Relate v${VER}" ]]; then
  curl -sSfL -o "$tmp/$CLI" "$BASE/$CLI"
  curl -sSfL -o "$tmp/SHA256SUMS" "$BASE/SHA256SUMS"
  (cd "$tmp" && grep " $CLI\$" SHA256SUMS | shasum -a 256 -c -)
  mkdir -p ~/.local/bin && install -m 755 "$tmp/$CLI" ~/.local/bin/relate
  xattr -d com.apple.quarantine ~/.local/bin/relate 2>/dev/null || true
fi
relate --version | head -1

mkdir -p vendor
[[ -f "vendor/$WHL" ]] || curl -sSfL -o "vendor/$WHL" "$BASE/$WHL"
uv add "./vendor/$WHL" >/dev/null
uv run python -c "import relate; print('python relate', relate.__version__)"

relate skill install --agent claude-code --force >/dev/null && echo "claude-code skill: $(relate skill check --agent claude-code 2>&1 | head -1)"
python3 tools/build_web.py
