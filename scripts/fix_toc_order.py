import re
import sys
from pathlib import Path

base = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
excl = {"awesome-lists-template", "awesome-lists-badges", "awesome"}
block_re = re.compile(
    r"(?ms)^([ \t]*badges\s*\[\]\s*\r?\n(?:[ \t]*\|[^\r\n]*\r?\n)+?)"
    r"(?:[ \t]*\r?\n)*"
    r"([ \t]*toc\s*=\s*auto\s*\r?\n)"
    r"((?:[ \t]*\|[^\r\n]*\r?\n|[ \t]*\r?\n)*)"
)

fixed = 0
for p in base.glob("*/src/README.mds"):
    if p.parts[-3] in excl:
        continue
    text = p.read_text(encoding="utf-8")

    def repl(m):
        header_badges = m.group(1).rstrip("\r\n")
        toc_line = m.group(2).strip()
        trailing = m.group(3)
        raw_lines = [ln for ln in header_badges.splitlines() if ln.strip()]
        badges_decl = raw_lines[0]
        badge_line = raw_lines[1] if len(raw_lines) > 1 else ""
        intro_lines = raw_lines[2:] + [
            ln.rstrip() for ln in trailing.splitlines() if ln.strip()
        ]
        parts = [badges_decl]
        if badge_line:
            parts.append(badge_line)
        if intro_lines:
            parts.append("")
            parts.extend(intro_lines)
        parts.append("")
        parts.append(toc_line)
        return "\n".join(parts) + "\n"

    new_text, n = block_re.subn(repl, text, count=1)
    if n and new_text != text:
        p.write_text(new_text, encoding="utf-8")
        fixed += 1

print(f"Reordered {fixed} files")
