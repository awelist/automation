#!/usr/bin/env bash
set -u

BASE_DIR=""
MESSAGE=""
DRY_RUN=0
NO_PUSH=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-dir) BASE_DIR="$2"; shift 2 ;;
    --message|-m) MESSAGE="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --no-push) NO_PUSH=1; shift ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_PATH="$(dirname "$SCRIPT_DIR")/config.json"

if [[ ! -f "$CONFIG_PATH" ]]; then
  echo "Missing config.json at $CONFIG_PATH" >&2
  exit 1
fi

read_cfg() {
  python3 -c "import json,sys; d=json.load(open(sys.argv[1])); v=d.get(sys.argv[2],''); print(' '.join(v) if isinstance(v,list) else v)" "$CONFIG_PATH" "$1"
}

[[ -z "$BASE_DIR" ]] && BASE_DIR="$(read_cfg base_dir)"
[[ -z "$MESSAGE" ]] && MESSAGE="$(read_cfg default_commit_message)"
MDSC="$(read_cfg mdsc_command)"
SRC_REL="$(read_cfg source_file)"
OUT_REL="$(read_cfg output_file)"
EXCLUDES=" $(read_cfg exclude_repos) "

if [[ -z "$BASE_DIR" ]]; then
  echo "Provide --base-dir or set base_dir in config.json." >&2
  exit 1
fi

for dir in "$BASE_DIR"/*/; do
  name="$(basename "$dir")"
  [[ "$EXCLUDES" == *" $name "* ]] && continue
  [[ ! -d "$dir/.git" || ! -f "$dir/$SRC_REL" ]] && continue

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[DRY-RUN] $name: $MDSC build --check $dir/$SRC_REL"
    continue
  fi

  if ! "$MDSC" build --check "$dir/$SRC_REL"; then
    echo "[FAIL-CHECK] $name" >&2
    continue
  fi
  if ! "$MDSC" build -o "$dir/$OUT_REL" "$dir/$SRC_REL"; then
    echo "[FAIL-BUILD] $name" >&2
    continue
  fi

  git -C "$dir" add "$OUT_REL" "$SRC_REL"
  if git -C "$dir" diff --cached --quiet; then
    echo "[UNCHANGED] $name"
    continue
  fi

  git -C "$dir" commit -m "$MESSAGE"
  if [[ "$NO_PUSH" -eq 0 ]]; then
    git -C "$dir" push || echo "[FAIL-PUSH] $name" >&2
  fi
done
