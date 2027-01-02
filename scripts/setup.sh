#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/ui.sh
source "$ROOT_DIR/scripts/lib/ui.sh"

cd "$ROOT_DIR"

ui_spin "Installing toolchain (mise)..." mise install || true

ui_step "Installing Ruby gems (core)"
cd "$ROOT_DIR/core"
if command -v bundle >/dev/null 2>&1; then
  ui_spin "bundle install..." bundle install
else
  ui_warn "bundler missing, run 'mise install' first"
fi

ui_step "Installing Node packages (website)"
cd "$ROOT_DIR/website"
if command -v pnpm >/dev/null 2>&1; then
  ui_spin "pnpm install..." pnpm install
else
  ui_warn "pnpm missing, skipping"
fi

cd "$ROOT_DIR"
if [ ! -f .env ]; then
  ui_step "Creating .env from .env.example"
  cp .env.example .env
  ui_ok "Created .env"
else
  ui_ok ".env already exists"
fi

cd "$ROOT_DIR/core"
ui_step "Preparing database"
ui_spin "rails db:prepare..." ./bin/rails db:prepare

if is_interactive && gum confirm "Reset database (rails db:reset)?"; then
  ui_spin "rails db:reset..." ./bin/rails db:reset
fi

cd "$ROOT_DIR"
ui_ok "Setup complete! Run 'mise run dev' to start."
