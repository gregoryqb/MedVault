---
inclusion: auto
name: git-strategy
description: Git branching, Conventional Commits, PRs/MRs, and branch naming. Use when committing, pushing, opening a PR/MR, or naming a branch. Do not use when creating or editing a spec.
---

# Git & Branching Strategy — MedVault (iOS)

Applies to the SwiftUI iOS client in this repository, hosted on **GitHub** (repository not created
yet). Code review happens through **Pull Requests (PRs)**, and the integration branch is **`develop`**.
GitHub access for PRs follows `tech.md` → `## GitHub access`.

There is no tracker. `MV` is a placeholder project key: number work items `MV-1`, `MV-2`, … in order
so branches and commits stay traceable.

## 1. Branch Model

| Branch     | Protection   | Purpose                                                             |
|------------|--------------|---------------------------------------------------------------------|
| `main`     | ✅ Protected | Release branch. Merged from `develop` via release PR only.          |
| `develop`  | ✅ Protected | Integration branch. All features merge here. Builds go to TestFlight. |
| `feature/*` | —           | New features. Branch off `develop`.                                 |
| `fix/*`    | —            | Bug fixes. Branch off `develop`.                                    |
| `hotfix/*` | —            | Critical production fixes. Branch off `main`.                        |
| `chore/*`  | —            | Config, tooling, maintenance. Branch off `develop`.                 |
| `docs/*`   | —            | Documentation-only changes. Branch off `develop`.                    |
| `refactor/*` | —          | Structural changes with no behavior change. Branch off `develop`.    |

Rules:

- Never commit or push directly to `main` or `develop` — always go through a PR.
- `hotfix/*` branches off `main`, and after release must be merged back into `develop`.
- Delete the source branch after merge.
- Keep branches short-lived (ideally < 3 days). Rebase onto `develop` regularly.

## 2. Branch Naming

```
feature/<ticket-id>-<short-description>  →  feature/MV-1-record-list
fix/<ticket-id>-<short-description>      →  fix/MV-87-detail-crash
hotfix/<ticket-id>-<short-description>   →  hotfix/MV-91-blank-screen
chore/<ticket-id>-<short-description>    →  chore/MV-110-add-swiftlint
docs/<ticket-id>-<short-description>     →  docs/MV-12-risk-analysis
refactor/<ticket-id>-<short-description> →  refactor/MV-55-extract-cipher
```

- Lowercase, hyphen-separated. No spaces, no underscores, no camelCase.
- Always include the ticket ID so the branch traces back to its work item.
- Keep the description to 3–5 words describing the outcome.

## 3. Commit Message Format

Follow the [Conventional Commits](https://www.conventionalcommits.org/) spec.

```
type(scope): short description in imperative mood

[optional body — what and why, not how]

Refs MV-42
```

**Types:** `feat` · `fix` · `docs` · `refactor` · `test` · `chore` · `ci` · `perf` · `build` · `style`

**Scopes:** `lock` · `records` · `detail` · `editor` · `search` · `export` · `settings` · `audit` ·
`navigation` · `persistence` · `security` · `design-system` · `config`

Rules:

- Subject line ≤ 72 characters, imperative mood, no trailing period.
- One logical change per commit.
- Breaking changes use `!` after the scope plus a `BREAKING CHANGE:` body footer.
- Never reference secrets, credentials, or record contents (PHI) in commit messages.
- HIPAA control commits name the row ID and section in the body
  (e.g. `Implements H-TS-02 (45 CFR 164.312(a)(2)(iii), eCFR 2026-12-08)`).

## 4. Workflow

```bash
# 1. Branch off develop
git checkout develop && git pull
git checkout -b feature/MV-1-record-list

# 2. Write code + tests. Commit often with Conventional Commits.

# 3. Run the local gates (build + test) before pushing — see enforcement-chain.md

# 4. Push and open a PR into develop
git push -u origin feature/MV-1-record-list
```

Then:

5. PR requires: pipeline green + at least 1 approval + PR description.
6. Squash merge into `develop`.

## 5. Pull Requests

- Target `develop` for features/fixes; `main` for releases and hotfixes.
- Title follows Conventional Commit format.
- Description: what changed, why, how tested, anything left out.
- Include before/after screenshots (light and dark mode) for UI changes. Screenshots use fixture
  data only, never real medical records.
- Keep PRs scoped to one feature or fix.
- Resolve all threads before merge.
- Rebase onto `develop` for linear history.

## 6. Release Flow

1. Cut a release PR from `develop` into `main`.
2. CI runs full build and test suites.
3. On merge, tag `main` with semantic version (`v1.0.0`).
4. Tags are never moved or deleted.
5. Bump version in a `chore(config):` commit on `develop`.

## 7. Hygiene & Safety

- Xcode `.gitignore`: `DerivedData/`, `build/`, `*.xcuserstate`, `xcuserdata/`, `.DS_Store`.
- No packages today, so there is no `Package.resolved`; commit it if a package is ever added.
- Never commit secrets, signing material, or real medical data (including test fixtures).
- No `push --force` on protected branches. Use `--force-with-lease` on feature branches only.
- Don't bypass hooks with `--no-verify`.
- Don't amend pushed commits; add new ones.
- `project.pbxproj` conflicts: take one side and re-add files in Xcode.
