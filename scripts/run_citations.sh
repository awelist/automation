#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="${1:-}"
if [[ -z "$BASE_DIR" ]]; then
  echo "Usage: $0 /path/to/awelist" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
python3 "$SCRIPT_DIR/generate_citation.py" "$BASE_DIR"
