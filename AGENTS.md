# AGENTS.md

Guidelines for coding agents in this beep monorepo.

## Layout

- [`core/`](core/) — Rails 8.1 backend → [`docs/core/DEVELOP.md`](docs/core/DEVELOP.md), [`docs/core/STYLE.md`](docs/core/STYLE.md), [`docs/core/ACCOUNT.md`](docs/core/ACCOUNT.md)
- [`apps/cli/`](apps/cli/) — Go CLI and runner binary (`beep`)
- [`apps/web/`](apps/web/) — TanStack Router → [`.agents/web.md`](.agents/web.md)
- [`apps/ios/`](apps/ios/) — SwiftUI iOS client (“Beep Up”, APNs channel)
- [`DESIGN.md`](DESIGN.md) — Unified minimal monochrome design system specification
- `apps/` — client apps (cli, web, ios, admin, mobile, desktop)
- `beeper_apps/` — runtime probe mini-apps / manifest templates
- `packages/` — shared TypeScript packages
- `scripts/` — monorepo setup / automation

## Development

```bash
mise setup
mise dev
```

`mise dev` → `scripts/dev.sh` prints subdomain URLs, then starts [`Procfile.dev`](Procfile.dev) via overmind:

- Core: http://core.${APP_HOST}:${CORE_PORT}
- Web: http://web.${APP_HOST}:${WEB_PORT}

`*.localhost` resolves to `127.0.0.1` (no hosts file). Login: `john@example.com`. Development is host-locked to `web.${APP_HOST}` / `core.${APP_HOST}`; `localhost` and any wrong `*.localhost` fail fast with a page showing the canonical URL.

Local CORS for web → core `/api/v1` is development-only: [`core/config/initializers/development_cors.rb`](core/config/initializers/development_cors.rb). Details: [`docs/core/DEVELOP.md`](docs/core/DEVELOP.md#local-cors-development-only).

### CLI (`beep-local`)

`beep-local` 是本地开发使用的，通过 mise 配置加载，直接运行当前 Go 代码：

```bash
beep-local --help
```

Dogfood the compiled CLI (overwrites an existing user install such as `~/.local/bin/beep`, not a GitHub release):

```bash
mise cli:install
```

## Rules

### Git & PR Workflow

- **PR-first development**: All development must go through Pull Requests (PRs). Work on dedicated feature/bugfix branches; do not push directly to `main`.
- **Worktree workflow**: When writing code or experimenting with features, always run `git fetch origin main` first and create a new branch in a `git worktree` from `origin/main` (e.g. `git worktree add -b <branch> .worktrees/<name> origin/main`; never branch from a potentially stale local `main`). Keep worktrees under `.worktrees/` (gitignored) at the repo root, and remove the worktree immediately once the work is done and the PR is opened.
- **Commit & PR title format**: `emoji [scope] The main change` — example: `✨ [core] Adopt shared account slug tenancy for personal and team`. PR title follows the exact same format.
- **No agent trailers**: Do not add agent trailers to commits (`Made-with:`, `Co-Authored-By: Claude`, Cursor, etc.). Message body only when it adds real context.
- **Auto-PR on completion**: Once a feature or bugfix is implemented and verified (checks/tests pass), commit, push the branch, create a PR, and remove the worktree automatically unless the user explicitly says not to.
- **Automated trunk release & versioning**: Merge/push to `main` triggers CI to compute the next semver, create the `v*` git tag, and open the GitHub Release. Local package manifests keep a placeholder version (e.g. `0.0.0`); CI injects the real release version at package time.
  - Version source of truth is the highest `vX.Y.Z` Git tag. Merges to `main` that touch CLI/iOS (or related release scripts) auto bump **patch**, create the tag + GitHub Release, and upload TestFlight when iOS paths changed.
  - Use `[minor]` / `[major]` in the PR/commit body to bump higher, or `[skip release]` on the HEAD subject to skip. Manual: Actions → **Release**.
  - Local/CI resolve via [`scripts/resolve-version.sh`](scripts/resolve-version.sh) (`BEEP_VERSION` → latest tag → legacy [`VERSION`](VERSION) → `0.0.0`). Docker still accepts `APP_VERSION` build arg.

### Code & Architecture

- **Simplicity first**: Keep everything from design to code as simple as possible. Avoid speculative over-engineering.
- **No speculative compatibility**: Do not add speculative backwards compatibility or legacy fallback code without asking first; confirm with the user to avoid unnecessary complexity.
- **File size limit**: Keep each agent-authored file under 5,000 tokens (bytes ÷ 4). Lockfiles and generated code sit outside this limit. Split a file that would cross it by responsibility: one module per concern, helpers and types in a sibling file, and a one-line pointer in the original naming the new path.

### Agent Behavior & Formatting

- **Clarify before assuming**: If something is unclear, ask questions.
- **Restricted skills**: Do not use superpower or other speculative-driven skills unless explicitly declared.
- **Table alignment**: Markdown tables must be auto-aligned (pad columns so pipes line up).

## Core

- API JSON responses use jbuilder views (`.json.jbuilder`), not inline hashes in controllers.
- Routes must be RESTful: model endpoints as CRUD with `resources`/`resource`; when an action doesn't map to CRUD, introduce a new resource (e.g. `resource :test, only: %i[create]`) instead of `post :xxx, on: :member/collection`. See [`docs/core/STYLE.md`](docs/core/STYLE.md#crud-controllers).
- Do not add gems or other package dependencies without asking first.
- Do not edit or commit [`core/db/queue_schema.rb`](core/db/queue_schema.rb), [`core/db/cable_schema.rb`](core/db/cable_schema.rb), or [`core/db/cache_schema.rb`](core/db/cache_schema.rb); use `bin/rails db:prepare` or per-DB `db:reset:primary` / `db:reset:queue` / `db:reset:cable` — not `db:migrate` or `db:schema:dump`, which overwrite those files when a secondary DB is empty.
