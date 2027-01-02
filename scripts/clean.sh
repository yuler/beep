#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/ui.sh
source "$ROOT_DIR/scripts/lib/ui.sh"

cd "$ROOT_DIR"

LOG_LABEL="core: logs & tmp (rails log:clear tmp:clear)"
DB_LABEL="core: storage (rm core/storage/*.sqlite3)"
NODE_LABEL="website: node_modules (rm website/node_modules)"
ENV_LABEL="root: .env (rm .env)"
FE_LABEL="core: frontend build (propshaft assets)"
ALL_LABEL="All of the above"

choices=$(gum choose --no-limit \
  --selected="$FE_LABEL" \
  --header="Space to select · Enter to confirm" \
  "$ALL_LABEL" \
  "$LOG_LABEL" \
  "$DB_LABEL" \
  "$NODE_LABEL" \
  "$ENV_LABEL" \
  "$FE_LABEL")

if [ -z "$choices" ]; then
  ui_ok "Nothing selected. Aborted."
  exit 0
fi

if ! gum confirm "This will remove the selected items. Continue?"; then
  ui_ok "Aborted."
  exit 0
fi

clean_logs() {
  ui_step "Clearing Rails logs and tmp"
  (cd core && ./bin/rails log:clear tmp:clear 2>/dev/null) || rm -rf core/log/* core/tmp/*
  ui_ok "Rails logs & tmp cleared"
}

clean_storage() {
  ui_step "Removing SQLite databases"
  rm -f core/storage/*.sqlite3 core/storage/*.sqlite3-shm core/storage/*.sqlite3-wal
  ui_ok "Storage cleared"
}

clean_node() {
  ui_step "Removing website/node_modules"
  rm -rf website/node_modules node_modules core/node_modules
  ui_ok "node_modules removed"
}

clean_env() {
  ui_step "Removing local .env files"
  rm -f .env
  ui_ok ".env removed"
}

clean_frontend() {
  ui_step "Removing Rails frontend build output"
  rm -rf core/app/assets/builds/application.css \
         core/app/assets/builds/.manifest.json \
         core/public/assets \
         core/tmp/cache/assets
  ui_ok "Rails frontend build output cleared"
}

while IFS= read -r line; do
  [ -z "$line" ] && continue
  case "$line" in
    "$ALL_LABEL")   clean_logs; clean_storage; clean_node; clean_env; clean_frontend; exit 0 ;;
    "$LOG_LABEL")  clean_logs ;;
    "$DB_LABEL")   clean_storage ;;
    "$NODE_LABEL") clean_node ;;
    "$ENV_LABEL")  clean_env ;;
    "$FE_LABEL")   clean_frontend ;;
  esac
done <<< "$choices"

ui_ok "Clean complete!"
