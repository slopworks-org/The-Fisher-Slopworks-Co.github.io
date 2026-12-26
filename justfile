# SPDX-FileCopyrightText: 2026 Slopworks
#
# SPDX-License-Identifier: AGPL-3.0-or-later

_default:
    @just --list --unsorted

# serve the site on http://localhost:PORT
serve port="8000":
    python3 -m http.server {{port}}

# redraw assets/og.png from assets/og.svg
og:
    rsvg-convert -w 1200 -h 630 -b '#fffcf3' assets/og.svg \
      | magick - -strip -define png:color-type=2 assets/og.png

# redraw assets/avatar.png from assets/avatar.svg
avatar:
    rsvg-convert -w 512 -h 512 -b '#b9a2ff' assets/avatar.svg \
      | magick - -strip -define png:color-type=2 assets/avatar.png

# run the REUSE license check
lint:
    @if command -v reuse >/dev/null 2>&1; then reuse lint; elif command -v uvx >/dev/null 2>&1; then uvx --with charset-normalizer reuse lint; else pipx run --spec 'reuse[charset-normalizer]' reuse lint; fi

# run the repo's full check gate
check:
    bash scripts/check.sh
