#!/usr/bin/env python3
"""Generate (or check) CITATION.cff for an Awesome List repository."""
import argparse
import json
import os
import re
import subprocess
import sys
from datetime import date
from pathlib import Path


def get_repo_slug(repo_dir: Path) -> str:
    if slug := os.environ.get("GITHUB_REPOSITORY"):
        return slug
    try:
        url = subprocess.check_output(
            ["git", "-C", str(repo_dir), "config", "--get", "remote.origin.url"],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip()
        m = re.search(r"github\.com[:/]([^/]+/[^/.]+)", url)
        if m:
            return m.group(1)
    except Exception:
        pass
    return f"awelist/{repo_dir.name}"


def get_title(repo_dir: Path, slug: str) -> str:
    readme = repo_dir / "README.md"
    if readme.exists():
        for line in readme.read_text(encoding="utf-8", errors="replace").splitlines():
            if line.startswith("# "):
                clean = re.sub(r"\[!\[.*?\]\(.*?\)\]\(.*?\)", "", line[2:])
                clean = re.sub(r"!\[.*?\]\(.*?\)", "", clean)
                clean = clean.strip()
                if clean:
                    return clean
    return slug.split("/")[-1].replace("-", " ").title()


def get_version(repo_dir: Path) -> str:
    manifest = repo_dir / "awesome-lists.json"
    if manifest.exists():
        try:
            data = json.loads(manifest.read_text(encoding="utf-8"))
            return str(data.get("template", {}).get("version", "1.0.0"))
        except Exception:
            pass
    return "1.0.0"


def build_cff(repo_dir: Path, released: str) -> tuple[str, str, str]:
    slug = get_repo_slug(repo_dir)
    title = get_title(repo_dir, slug)
    version = get_version(repo_dir)

    cff = f"""cff-version: 1.2.0
title: "{title}"
message: "If you reference this curated list, please cite it as below."
type: dataset
authors:
  - family-names: Himpfen
    given-names: Brandon
repository-code: "https://github.com/{slug}"
url: "https://github.com/{slug}"
license: CC0-1.0
version: "{version}"
date-released: "{released}"
"""
    return cff, slug, version


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate or check CITATION.cff from awesome-lists.json, README.md, and git metadata."
    )
    parser.add_argument(
        "--repo",
        type=Path,
        default=Path("."),
        help="Path to the target Awesome List repository (default: current directory).",
    )
    parser.add_argument(
        "--date",
        default=os.environ.get("RELEASE_DATE", date.today().isoformat()),
        help="Release date in YYYY-MM-DD format (default: today).",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Check if CITATION.cff matches generated output without writing changes.",
    )
    args = parser.parse_args()

    repo_dir = args.repo.resolve()
    if not repo_dir.is_dir():
        print(f"Error: directory not found: {repo_dir}", file=sys.stderr)
        return 1

    expected, slug, version = build_cff(repo_dir, args.date)
    cff_path = repo_dir / "CITATION.cff"

    if args.check:
        if not cff_path.exists():
            print(f"[DRIFT] Missing CITATION.cff in {repo_dir.name}")
            return 1
        actual = cff_path.read_text(encoding="utf-8")
        if actual != expected:
            print(f"[DRIFT] CITATION.cff out of date in {repo_dir.name}")
            return 1
        print(f"[OK] {slug} (v{version})")
        return 0

    cff_path.write_text(expected, encoding="utf-8")
    print(f"Generated CITATION.cff for {slug} (v{version})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
