#!/usr/bin/env bash
# Resolve Beep iOS marketing version (delegates to scripts/resolve-version.sh).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "$ROOT/scripts/resolve-version.sh"
