#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${1:-$ROOT/build}"
SOLC_BIN="${SOLC_BIN:-solc}"

if [[ "$OUT_DIR" == "--help" ]]; then
  echo "usage: bash scripts/compile.sh [output-dir]"
  echo "environment: SOLC_BIN (default: solc)"
  exit 0
fi

if [[ -z "$OUT_DIR" || "$OUT_DIR" == -* ]]; then
  echo "invalid output directory: $OUT_DIR" >&2
  exit 2
fi

mkdir -p "$OUT_DIR"
mapfile -t sources < <(find "$ROOT/src" -maxdepth 1 -name '*.sol' -print | sort)
if [[ ${#sources[@]} -eq 0 ]]; then
  echo "no Solidity sources found under $ROOT/src" >&2
  exit 1
fi

for source in "${sources[@]}"; do
  echo "compiling ${source#"$ROOT/"}"
  "$SOLC_BIN" --bin --abi --overwrite -o "$OUT_DIR" "$source"
done

echo "artifacts written to $OUT_DIR"
