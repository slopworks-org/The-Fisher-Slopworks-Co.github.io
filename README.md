<!--
SPDX-FileCopyrightText: 2026 Slopworks
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# slopworks.org

The public landing page for [Slopworks](https://github.com/slopworks-org).
One static page with zero runtime dependencies, served to
**[slopworks.org](https://slopworks.org)** via GitHub Pages.

## Develop

```bash
just serve      # preview on http://localhost:8000
just og         # redraw assets/og.png after editing assets/og.svg
just avatar     # redraw assets/avatar.png after editing assets/avatar.svg
just lint       # run the REUSE license check
just check      # run the full validation gate
```

`just og` and `just avatar` need `rsvg-convert` and ImageMagick; `just lint` needs `reuse` (or `uvx`/`pipx`).

## License

AGPL-3.0-or-later. See [LICENSE](LICENSE). Bundled font subsets in `assets/fonts/`
are licensed under the SIL Open Font License 1.1 (`LICENSES/OFL-1.1.txt`). This
repository is [REUSE](https://reuse.software/)-compliant.
