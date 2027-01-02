# beep

Polyglot monorepo for the beep project.

## Structure

```text
.
├── mise.toml             # Toolchain versions & unified task runner
├── core/                 # Rails 8.1 backend (API, Solid Queue, core logic)
├── website/              # TanStack Start / Router web app (self-contained pnpm)
├── cli/                  # Go CLI & self-hosted runner binary (`beep`)
├── ios/                  # SwiftUI iOS client (Beep Up / APNs channel)
├── plugins/
│   └── omarchy/          # Omarchy status bar plugin
├── beeper_apps/          # Runtime probe mini-apps & manifest templates
├── project.inlang/       # Shared UI message JSON (core + website)
├── design/               # Brand & icon source assets
├── prototypes/           # Throwaway UI/interaction prototypes
├── scripts/              # Setup, install, and automation scripts
└── docs/                 # Architecture, development, and deployment docs
```

## Core (Rails)

Opinionated Rails 8.1 backend for rapid development.

- **Solid:** Solid Queue, Solid Cache, and Solid Cable on SQLite
- **Multi-tenancy:** Shared slug namespace `/{slug}/...` for personal and team accounts (see [docs/core/ACCOUNT.md](docs/core/ACCOUNT.md), [AccountSlug::Extractor](core/config/initializers/account_slug.rb))
- **API:** Cookie + token authenticated controllers

## Development

```bash
mise run setup
mise run dev
mise run menu   # interactive task picker
```

`mise run dev` prints local subdomain URLs on start, then runs [`Procfile.dev`](Procfile.dev) via overmind (`*.localhost` resolves to `127.0.0.1` — no `/etc/hosts` needed):

| App     | Canonical URL                        |
| ------- | ------------------------------------ |
| website | http://web.${APP_HOST}:${WEB_PORT}   |
| core    | http://core.${APP_HOST}:${CORE_PORT} |

Hosts come from root `.env` (`APP_HOST`, `CORE_PORT`, `WEB_PORT`). Development is locked to the canonical host only — Vite accepts `web.${APP_HOST}`, Rails accepts `core.${APP_HOST}`. A wrong host or plain `localhost` fails fast with a page telling you the canonical URL, instead of serving this app.

Login: `john@example.com`

### CLI (`beep-local` & `cli:install`)

`beep-local` 是本地开发使用的，通过 mise 配置加载，直接运行当前 `cli/` Go 代码：

```bash
beep-local --help
```

Switch `~/.local/bin/beep` between local build and GitHub Release:

```bash
mise run cli:install       # build cli/.build/beep & symlink local
mise run cli:install:prod  # cache GitHub Release & symlink prod
mise run cli:status        # inspect active symlink & version
```

## Docker Compose (local quick start)

```bash
cp .env.example .env
# Set SECRET_KEY_BASE (`cd core && bin/rails secret`).

cp compose.example.yml compose.yml
docker compose pull    # or: docker compose build
docker compose up -d
```

Compose forces Mode B (host-only cookies; Nitro proxies `/api` → core), so a Mode A `mise` `.env` is fine to reuse.

- Website: http://localhost:3000 (TanStack Start Node SSR; `/api` proxied to core)
- Core: http://localhost:3001 (optional direct access)

Images: `ghcr.io/yuler/beep` and `ghcr.io/yuler/beep-website` (see `core-push-image.yml` / `website-push-image.yml`).
