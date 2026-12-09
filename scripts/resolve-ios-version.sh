#!/usr/bin/env bash
# Resolve Beep iOS marketing version from repo root VERSION (or BEEP_VERSION override).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SEMVER_REGEX='^([0-9]+)\.([0-9]+)\.([0-9]+)(-([0-9A-Za-z.-]+))?$'

clean_version() {
  local raw="$1"
  raw="${raw#v}"
  printf '%s' "$raw" | tr -d '[:space:]'
}

if [[ -n "${BEEP_VERSION:-}" ]]; then
  candidate="$(clean_version "$BEEP_VERSION")"
  if [[ ! "$candidate" =~ $SEMVER_REGEX ]]; then
    echo "Invalid BEEP_VERSION: ${BEEP_VERSION} (expected X.Y.Z)" >&2
    exit 1
  fi
  printf '%s\n' "$candidate"
  exit 0
fi

if [[ -f "$ROOT/VERSION" ]]; then
  candidate="$(clean_version "$(cat "$ROOT/VERSION")")"
  if [[ "$candidate" =~ $SEMVER_REGEX ]]; then
    printf '%s\n' "$candidate"
    exit 0
  fi
fi

printf '0.0.0\n'
