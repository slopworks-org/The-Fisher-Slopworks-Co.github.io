# slopworks.org

Plain static HTML, CSS, and JS—no build step, package manager, or dependencies.

- **Check gate:** `just check`
- **OG image:** after editing `assets/og.svg`, run `just og` and commit both files.

### Definition of done

- **English only** across code, comments, docs, commits, issues, and PRs (except localization).
- **Branching & PRs:** never commit to `main` or merge locally; branch off `origin/main` as `<type>/<short-task>` (`fix/`, `feat/`, `refactor/`, `chore/`), one cohesive change per PR, squash-merge on GitHub.
- **PR title & commits:** conventional commit with a required scope (enforced by `.github/workflows/pr-title.yml`; add new scopes there) and zero AI attribution in commits, PR title, or PR body.
- **Before opening:** `just check` green, then open the PR and report its URL.
