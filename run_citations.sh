#!/usr/bin/env bash
set -euo pipefail

BASE_DIR=""
SCRIPT="$BASE_DIR/generate_citation.py"

if [[ ! -f "$SCRIPT" ]]; then
  echo "Error: generate_citation.py not found at $SCRIPT" >&2
  exit 1
fi

for dir in "$BASE_DIR"/*/; do
  repo_name="$(basename "$dir")"

  # Skip the template repo itself and non-git directories
  if [[ "$repo_name" == "awesome-lists-template" ]] || [[ ! -d "$dir/.git" ]]; then
    continue
  fi

  # Pass --check (or any other flags) through if provided to this script
  python "$SCRIPT" --repo "$dir" "$@"
done
