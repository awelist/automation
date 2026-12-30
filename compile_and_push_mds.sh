#!/usr/bin/env bash
set -euo pipefail

BASE_DIR=""
DRY_RUN=0
NO_PUSH=0
COMMIT_MSG="chore: compile src/README.mds to README.md"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --no-push) NO_PUSH=1; shift ;;
    -m|--message) COMMIT_MSG="$2"; shift 2 ;;
    *) shift ;;
  esac
done

if ! command -v mdsc >/dev/null 2>&1; then
  echo "Error: mdsc was not found on PATH." >&2
  exit 1
fi

compiled=0
pushed=0
failed=()

for dir in "$BASE_DIR"/*/; do
  repo_name="$(basename "$dir")"

  case "$repo_name" in
    awesome-lists-template|awesome-lists-badges|awesome)
      continue
      ;;
  esac

  if [[ ! -d "$dir/.git" ]]; then
    continue
  fi

  mds="$dir/src/README.mds"
  readme="$dir/README.md"

  if [[ ! -f "$mds" ]]; then
    continue
  fi

  status="$(git -C "$dir" status --porcelain 2>/dev/null || true)"
  needs_compile=0

  if [[ ! -f "$readme" ]] || [[ "$mds" -nt "$readme" ]]; then
    needs_compile=1
  fi

  if echo "$status" | grep -qE 'src(/|\\)README\.mds'; then
    needs_compile=1
  fi

  if [[ "$needs_compile" -eq 0 && -z "$status" ]]; then
    continue
  fi

  echo "[REPO] $repo_name"

  if [[ "$needs_compile" -eq 1 ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "  [DRY-RUN] Would compile: mdsc build -o README.md src/README.mds"
    else
      if ! (cd "$dir" && mdsc build -o README.md src/README.mds); then
        echo "  [FAIL] mdsc failed in $repo_name"
        failed+=("$repo_name")
        continue
      fi
      compiled=$((compiled + 1))
      echo "  [COMPILED] src/README.mds -> README.md"
    fi
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [DRY-RUN] Would stage, commit, and push changes"
    continue
  fi

  status_now="$(git -C "$dir" status --porcelain 2>/dev/null || true)"
  if [[ -z "$status_now" ]]; then
    echo "  [SKIP] No changes to commit"
    continue
  fi

  git -C "$dir" add -A
  if ! git -C "$dir" commit -m "$COMMIT_MSG" >/dev/null; then
    echo "  [FAIL] git commit failed in $repo_name"
    failed+=("$repo_name")
    continue
  fi

  if [[ "$NO_PUSH" -eq 0 ]]; then
    if ! git -C "$dir" push; then
      echo "  [FAIL] git push failed in $repo_name"
      failed+=("$repo_name")
      continue
    fi
    pushed=$((pushed + 1))
    echo "  [PUSHED] Committed and pushed $repo_name"
  else
    echo "  [COMMITTED] (--no-push set)"
  fi
done

echo ""
echo "Summary: compiled=$compiled, pushed=$pushed, failed=${#failed[@]}"
if [[ ${#failed[@]} -gt 0 ]]; then
  echo "Failed repos: ${failed[*]}"
  exit 1
fi
