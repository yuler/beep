#!/usr/bin/env bash
# Omarchy status bar plugin installer for Beep.
# Links a plugin dir (default: this checkout's plugins/omarchy) to
# ~/.config/omarchy/plugins/beep and rescans Omarchy shell plugins.
#
# Usage:
#   scripts/omarchy-plugin.sh [PLUGIN_DIR]  link PLUGIN_DIR (omarchy:install / omarchy:install:prod)
#   scripts/omarchy-plugin.sh --status      show which plugin copy is active (omarchy:status)
#
# Env:
#   OMARCHY_SKIP_RELOAD=1  skip rescanning Omarchy shell (useful for tests)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/ui.sh
source "$ROOT_DIR/scripts/lib/ui.sh"

REPO_PLUGIN="$ROOT_DIR/plugins/omarchy"
PROD_PLUGIN="${XDG_DATA_HOME:-$HOME/.local/share}/beep/prod/omarchy"

OMARCHY_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy"
PLUGINS_DIR="$OMARCHY_CONFIG_DIR/plugins"
TARGET_LINK="$PLUGINS_DIR/beep"

if [[ "${1:-}" == "--status" ]]; then
  if [[ -L "$TARGET_LINK" ]]; then
    current="$(readlink "$TARGET_LINK")"
    case "$current" in
      "$PROD_PLUGIN")
        kind="prod $(cat "$PROD_PLUGIN/VERSION" 2>/dev/null || echo "(unknown version)")"
        ;;
      */plugins/omarchy)
        kind="dev checkout"
        ;;
      *)
        kind="custom"
        ;;
    esac
    ui_step "$TARGET_LINK -> $current [$kind]"
  elif [[ -e "$TARGET_LINK" ]]; then
    ui_warn "$TARGET_LINK is not a symlink (installed manually?)"
  else
    ui_step "Beep Omarchy plugin is not installed ($TARGET_LINK missing)"
  fi
  exit 0
fi

SOURCE_PLUGIN="${1:-$REPO_PLUGIN}"
if [[ ! -d "$SOURCE_PLUGIN" ]]; then
  ui_err "Source plugin directory not found: $SOURCE_PLUGIN"
  exit 1
fi
SOURCE_PLUGIN="$(cd "$SOURCE_PLUGIN" && pwd)"

mkdir -p "$PLUGINS_DIR"
if [[ -e "$TARGET_LINK" && ! -L "$TARGET_LINK" ]]; then
  ui_err "$TARGET_LINK already exists and is not a symlink. Remove it first to switch to symlink-managed installs."
  exit 1
fi

ln -sfn "$SOURCE_PLUGIN" "$TARGET_LINK"
ui_ok "Linked $TARGET_LINK -> $SOURCE_PLUGIN"

if [[ "${OMARCHY_SKIP_RELOAD:-}" == "1" ]]; then
  ui_step "Skipped Omarchy shell reload (OMARCHY_SKIP_RELOAD=1)"
  exit 0
fi

omarchy_shell="$(command -v omarchy-shell 2>/dev/null || true)"
for candidate in /usr/bin/omarchy-shell /usr/share/omarchy/bin/omarchy-shell; do
  [[ -z "$omarchy_shell" && -x "$candidate" ]] && omarchy_shell="$candidate"
done

if [[ -n "$omarchy_shell" ]]; then
  "$omarchy_shell" shell rescanPlugins >/dev/null 2>&1 || true
  ui_ok "Rescanned Omarchy shell plugins"
else
  ui_warn "omarchy-shell not found; reload Omarchy shell manually if running on Linux"
fi
