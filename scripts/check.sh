#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 The Fisher Slopworks Co
#
# SPDX-License-Identifier: AGPL-3.0-or-later

set -euo pipefail

echo "Checking scripts..."
bash -n scripts/check.sh

echo "Checking AGENTS.md..."
if [[ ! -f AGENTS.md || -L AGENTS.md || -e CLAUDE.md ]]; then
  echo "AGENTS.md must be a regular file and CLAUDE.md must not exist" >&2
  exit 1
fi

echo "Validating YAML and JSON..."
find .github -type f \( -name '*.yml' -o -name '*.yaml' \) -exec ruby -ryaml -e 'ARGV.each { |f| YAML.safe_load(File.read(f)) }' {} +
python3 -m json.tool .claude/settings.json >/dev/null

echo "Validating static site files..."
python3 - <<'PY'
import html
import pathlib
import re
import xml.etree.ElementTree as ET
from collections import Counter

for xml_path in ["sitemap.xml", *sorted(pathlib.Path("assets").glob("*.svg"))]:
    ET.parse(xml_path)

for required in ["CNAME", "robots.txt", "llms.txt", "LICENSE"]:
    p = pathlib.Path(required)
    if not p.is_file() or p.stat().st_size == 0:
        raise SystemExit(f"Missing or empty required file: {required}")

if not pathlib.Path(".nojekyll").is_file():
    raise SystemExit("Missing required file: .nojekyll")

index_text = pathlib.Path("index.html").read_text(encoding="utf-8")
if not index_text.lstrip().startswith("<!DOCTYPE html>"):
    raise SystemExit("index.html must start with <!DOCTYPE html>")
if '<html lang="en">' not in index_text:
    raise SystemExit('index.html must declare <html lang="en">')

for ref in re.findall(r'(?:href|src|content)="(?:https://slopworks\.org/)?(assets/[^"]+)"', index_text):
    if not pathlib.Path(ref).is_file():
        raise SystemExit(f"Missing local asset referenced in index.html: {ref}")

cards = re.findall(r'<li class="card" data-cat="([^"]+)">', index_text)
counts = Counter(cards)
chips = re.findall(r'data-filter="([^"]+)"[^>]*>[^<]*<b>(\d+)</b>', index_text)
if not chips:
    raise SystemExit("No filter chips found in index.html")
for filt, num in chips:
    expected = len(cards) if filt == "all" else counts.get(filt, 0)
    if int(num) != expected:
        raise SystemExit(f"Filter chip '{filt}' shows {num}, expected {expected}")

llms_raw = pathlib.Path("llms.txt").read_text(encoding="utf-8")
tools_match = re.search(r"^## Tools\s*\n(.*?)(?:^## |\Z)", llms_raw, re.MULTILINE | re.DOTALL)
if not tools_match:
    raise SystemExit("Missing '## Tools' section in llms.txt")
llms_names = [
    " ".join(name.split()).lower()
    for name in re.findall(r"^- \[([^\]]+)\]\(", tools_match.group(1), re.MULTILINE)
]
raw_names = re.findall(r'<h3 class="card__name">([^<]+)</h3>', index_text)
index_names = [" ".join(html.unescape(n).split()).lower() for n in raw_names]
missing_in_llms = sorted(set(index_names) - set(llms_names))
extra_in_llms = sorted(set(llms_names) - set(index_names))
if missing_in_llms:
    raise SystemExit(f"Projects in index.html missing from llms.txt: {', '.join(missing_in_llms)}")
if extra_in_llms:
    raise SystemExit(f"Projects in llms.txt missing from index.html: {', '.join(extra_in_llms)}")
if len(index_names) != len(set(index_names)) or len(llms_names) != len(set(llms_names)):
    raise SystemExit("Duplicate project entries in index.html or llms.txt")

spdx_exts = {".html", ".css", ".js", ".sh", ".yml", ".yaml", ".svg", ".xml", ".py", ".ts"}
spdx_names = {"justfile", "robots.txt", "CODEOWNERS"}
for p in sorted(pathlib.Path(".").rglob("*")):
    if not p.is_file() or ".git" in p.parts:
        continue
    if p.suffix in spdx_exts or p.name in spdx_names:
        head = p.read_text(encoding="utf-8")[:500]
        if "SPDX-FileCopyrightText:" not in head or "SPDX-License-Identifier:" not in head:
            raise SystemExit(f"Missing inline SPDX header in {p}")
PY

echo "Running REUSE lint..."
if command -v reuse >/dev/null 2>&1; then
  reuse lint
elif command -v uvx >/dev/null 2>&1; then
  uvx --with charset-normalizer reuse lint
elif command -v pipx >/dev/null 2>&1; then
  pipx run --spec 'reuse[charset-normalizer]' reuse lint
else
  echo "Neither reuse, uvx, nor pipx is available to run REUSE lint" >&2
  exit 1
fi
