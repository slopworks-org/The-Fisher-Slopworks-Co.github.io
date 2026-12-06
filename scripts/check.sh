#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 The Fisher Slopworks Co
#
# SPDX-License-Identifier: AGPL-3.0-or-later

set -euo pipefail

echo "Checking scripts..."
bash -n scripts/check.sh

echo "Checking AGENTS.md symlink..."
if [[ ! -L AGENTS.md || "$(readlink AGENTS.md)" != "CLAUDE.md" ]]; then
  echo "AGENTS.md must be a symlink to CLAUDE.md" >&2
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

for ref in re.findall(r'(?:href|src)="(assets/[^"]+)"', index_text):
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

llms_text = pathlib.Path("llms.txt").read_text(encoding="utf-8").lower()
names = re.findall(r'<h3 class="card__name">([^<]+)</h3>', index_text)
for raw_name in names:
    normalized = " ".join(html.unescape(raw_name).split()).lower()
    if normalized not in llms_text:
        raise SystemExit(f"Project '{normalized}' from index.html missing from llms.txt")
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
