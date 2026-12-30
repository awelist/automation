# awelist Automation

Automation scripts and maintenance utilities for the `awelist` organization repositories (~417 Awesome Lists).

## Prerequisites

- **Git** (configured with push access to `awelist/*`)
- **mdsc** (`mdsclang` CLI) available on `PATH`
- **Python 3.10+**
- **PowerShell 5.1+** (Windows) or **Bash** (macOS/Linux/WSL)

## Repository Layout

```text
.
├── .github/
│   └── workflows/
│       └── ci.yml                  # Syntax checks for Python, Bash, and PowerShell
├── artifacts/                      # Timestamped run logs/reports (gitignored)
├── scripts/
│   ├── compile_and_push_mds.ps1    # Build src/README.mds -> README.md & push
│   ├── compile_and_push_mds.sh     # Bash equivalent
│   ├── generate_citation.py        # Drop in your existing generate_citation.py
│   ├── run_citations.ps1           # Batch runner for generate_citation.py (PS)
│   ├── run_citations.sh            # Batch runner for generate_citation.py (Bash)
│   ├── fix_mds.py                  # Convert multi-line custom() badges to raw Markdown
│   ├── fix_toc_order.py            # Reorder intro lines before `toc = auto`
│   ├── update_mds_org_and_badges.ps1
│   ├── update_mds_links_and_badges.ps1
│   ├── update_mds_list_formatting.ps1
│   └── fix_mojibake_emdash.ps1     # Repair â€” mojibake to UTF-8 em dash (U+2014)
├── config.json                     # Shared config (exclusions, paths, defaults)
└── README.md
```

## Configuration

Set `base_dir` in `config.json` (or copy it to `config.local.json`), or pass `-BaseDir` / `--base-dir` at runtime. Leaving `base_dir` blank keeps the repository portable.

## Common Workflows

### 1. Validate a single file with `mdsc`

Note that Go's `flag` package stops parsing flags after the first positional argument—always place flags **before** the input file:

```cmd
mdsc build --check awesome-zig\src\README.mds
mdsc build -o awesome-zig\README.md awesome-zig\src\README.mds
```

### 2. Compile `src/README.mds` → `README.md` and push

Dry run (no commits or pushes):

```cmd
powershell -ExecutionPolicy Bypass -File scripts\compile_and_push_mds.ps1 -BaseDir "C:\path\to\awelist" -WhatIf
```

Compile and commit locally without pushing:

```cmd
powershell -ExecutionPolicy Bypass -File scripts\compile_and_push_mds.ps1 -BaseDir "C:\path\to\awelist" -NoPush
```

Compile, commit, and push:

```cmd
powershell -ExecutionPolicy Bypass -File scripts\compile_and_push_mds.ps1 -BaseDir "C:\path\to\awelist" -Message "chore: compile src/README.mds to README.md"
```

### 3. Batch `.mds` maintenance scripts

All PowerShell maintenance scripts write **UTF-8 without BOM** and use `[char]0x2014` for em dashes so Windows PowerShell 5.1 does not introduce mojibake. Always run `-WhatIf` first.

```cmd
powershell -ExecutionPolicy Bypass -File scripts\update_mds_list_formatting.ps1 -BaseDir "C:\path\to\awelist" -WhatIf
```

## Migrating Existing Files

Copy your existing `generate_citation.py` (and any custom logic from `compile_and_push_mds.*` / `run_citations.*`) into `scripts/` to preserve full parity.
