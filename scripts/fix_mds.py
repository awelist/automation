import re
import sys
from pathlib import Path

base = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
excl = {"awesome-lists-template", "awesome-lists-badges", "awesome"}
pat = re.compile(r"(?ms)^\s*badges\s*=?\s*\[\s*\n(.*?)\n\s*\]\s*$")
item = re.compile(r'custom\("([^"]+)",\s*"([^"]+)",\s*"([^"]+)"\)')

fixed = 0
for p in base.glob("*/src/README.mds"):
    if p.parts[-3] in excl:
        continue
    text = p.read_text(encoding="utf-8")
    m = pat.search(text)
    if not m:
        continue
    badges_md = " ".join(
        f"[![{a}]({b})]({c})" for a, b, c in item.findall(m.group(1))
    )
    replacement = "  badges []\n" + (f"  | {badges_md}\n" if badges_md else "")
    new_text = text[: m.start()] + replacement + text[m.end() :]
    if new_text != text:
        p.write_text(new_text, encoding="utf-8")
        fixed += 1

print(f"Fixed {fixed} files")
