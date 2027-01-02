#!/usr/bin/env bash
# Switch `~/.local/bin/beep` between the local checkout build (`cli/.build/beep`)
# and the cached GitHub Release binary (`~/.local/share/beep/prod/beep`).
#
# Usage:
#   scripts/cli-install.sh local [--no-build]
#   scripts/cli-install.sh prod [--update] [--version VER]
#   scripts/cli-install.sh status
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/ui.sh
source "$ROOT_DIR/scripts/lib/ui.sh"

BIN_DIR="${BEEP_INSTALL_DIR:-${INSTALL_DIR:-${XDG_BIN_HOME:-$HOME/.local/bin}}}"
LINK_PATH="${BIN_DIR}/beep"
LOCAL_BIN="${ROOT_DIR}/cli/.build/beep"
PROD_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/beep/prod"
PROD_BIN="${PROD_DIR}/beep"
INSTALL_SCRIPT="${ROOT_DIR}/install.sh"

usage() {
  cat <<'EOF'
Usage: scripts/cli-install.sh <command> [options]

Commands:
  local [--no-build]               Build cli/.build/beep and symlink ~/.local/bin/beep to it
  prod  [--update] [--version VER] Symlink ~/.local/bin/beep to cached GitHub Release binary
  status                           Show whether ~/.local/bin/beep points to local or prod
EOF
}

resolve_path() {
  local p="$1"
  if command -v realpath >/dev/null 2>&1; then
    realpath "$p" 2>/dev/null && return 0
  fi
  if command -v readlink >/dev/null 2>&1; then
    readlink -f "$p" 2>/dev/null && return 0
  fi
  printf '%s\n' "$p"
}

is_homebrew_path() {
  local lower
  lower="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  case "$lower" in
    */cellar/*|*/homebrew/*|*/.linuxbrew/*) return 0 ;;
  esac
  return 1
}

guard_bin_dir() {
  if is_homebrew_path "$BIN_DIR" || is_homebrew_path "$LINK_PATH"; then
    ui_err "Refusing to modify a Homebrew-managed path ($LINK_PATH). Set BEEP_INSTALL_DIR=~/.local/bin."
    exit 1
  fi
}

print_status() {
  if [[ ! -e "$LINK_PATH" && ! -L "$LINK_PATH" ]]; then
    printf 'status:  not installed (%s does not exist)\n' "$LINK_PATH"
    return 0
  fi

  local mode="standalone"
  local target="$LINK_PATH"

  if [[ -L "$LINK_PATH" ]]; then
    target="$(resolve_path "$LINK_PATH")"
    if [[ "$target" == "$(resolve_path "$LOCAL_BIN")" ]]; then
      mode="local"
    elif [[ "$target" == "$(resolve_path "$PROD_BIN")" ]]; then
      mode="prod (cached)"
    else
      mode="custom symlink"
    fi
  fi

  local version="unavailable"
  if [[ -x "$LINK_PATH" ]]; then
    version="$("$LINK_PATH" version 2>/dev/null || printf 'unknown')"
  else
    version="broken target"
  fi

  printf 'mode:    %s\n' "$mode"
  printf 'entry:   %s\n' "$LINK_PATH"
  if [[ "$target" != "$LINK_PATH" ]]; then
    printf 'target:  %s\n' "$target"
  fi
  printf 'version: %s\n' "$version"
}

build_local_cli() {
  local version git_commit build_date
  version="$("$ROOT_DIR/scripts/resolve-version.sh")"
  git_commit="$(git -C "$ROOT_DIR" rev-parse --short HEAD 2>/dev/null || echo "unknown")"
  build_date="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  mkdir -p "${ROOT_DIR}/cli/.build"
  (
    cd "${ROOT_DIR}/cli"
    go build -ldflags="-s -w \
      -X beep/internal/version.Version=${version} \
      -X beep/internal/version.GitCommit=${git_commit} \
      -X beep/internal/version.BuildDate=${build_date}" \
      -o .build/beep .
  )
}

cmd_local() {
  local should_build=1
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-build)
        should_build=0
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        ui_err "Unknown option for 'local': $1"
        exit 1
        ;;
    esac
  done

  guard_bin_dir

  if [[ "$should_build" -eq 1 ]]; then
    ui_spin "Building local beep CLI..." build_local_cli
  fi

  if [[ ! -x "$LOCAL_BIN" ]]; then
    ui_err "Local binary not found or not executable: ${LOCAL_BIN}"
    exit 1
  fi

  mkdir -p "$BIN_DIR"
  ln -sfn "$LOCAL_BIN" "$LINK_PATH"
  ui_ok "Switched beep CLI to local"
  print_status
  ui_step "Restart running daemons if needed: beep service restart"
}

cmd_prod() {
  local force_update=0
  local version=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --update)
        force_update=1
        shift
        ;;
      --version)
        [[ $# -ge 2 ]] || { ui_err "--version requires a value"; exit 1; }
        version="$2"
        force_update=1
        shift 2
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        ui_err "Unknown option for 'prod': $1"
        exit 1
        ;;
    esac
  done

  guard_bin_dir

  if [[ "$force_update" -eq 1 || ! -x "$PROD_BIN" ]]; then
    ui_step "Downloading production beep CLI into ${PROD_DIR}..."
    mkdir -p "$PROD_DIR"
    if [[ -n "$version" ]]; then
      BEEP_INSTALL_DIR="$PROD_DIR" BEEP_VERSION="$version" sh "$INSTALL_SCRIPT"
    else
      BEEP_INSTALL_DIR="$PROD_DIR" sh "$INSTALL_SCRIPT"
    fi
  fi

  if [[ ! -x "$PROD_BIN" ]]; then
    ui_err "Production binary not found at ${PROD_BIN}"
    exit 1
  fi

  mkdir -p "$BIN_DIR"
  ln -sfn "$PROD_BIN" "$LINK_PATH"
  ui_ok "Switched beep CLI to prod"
  print_status
  ui_step "Restart running daemons if needed: beep service restart"
}

main() {
  local cmd="${1:-status}"
  shift || true

  case "$cmd" in
    local)  cmd_local "$@" ;;
    prod)   cmd_prod "$@" ;;
    status) print_status ;;
    -h|--help) usage ;;
    *)
      ui_err "Unknown command: ${cmd} (expected: local, prod, status)"
      exit 1
      ;;
  esac
}

main "$@"
