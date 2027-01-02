#!/usr/bin/env bash
# Install the Beep Omarchy plugin from the highest vX.Y.Z GitHub tag (no extra
# release asset required: extracts plugins/omarchy from the tag's source tarball),
# caches it in ~/.local/share/beep/prod/omarchy, and symlinks it via omarchy-plugin.sh.
#
# Env:
#   BEEP_REPO           GitHub owner/name (default: yuler/beep)
#   BEEP_OMARCHY_TAG    Pin a specific tag (default: highest vX.Y.Z tag on GitHub)
#   XDG_DATA_HOME       Cache base dir (default: ~/.local/share)
#   XDG_CONFIG_HOME     Omarchy config base dir (default: ~/.config)
#   OMARCHY_SKIP_RELOAD Set to 1 to skip reloading omarchy-shell
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/ui.sh
source "${ROOT_DIR}/scripts/lib/ui.sh"

REPO="${BEEP_REPO:-yuler/beep}"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/beep/prod/omarchy"

work="$(mktemp -d -t beep-omarchy.XXXXXX)"
trap 'rm -rf "$work"' EXIT

ui_header "Install Beep Omarchy plugin (production)"

use_gh=false
command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1 && use_gh=true

resolve_latest_tag() {
  local raw
  if $use_gh; then
    raw="$(gh api --paginate "repos/${REPO}/tags" --jq '.[].name')"
  else
    raw="$(curl -fsSL "https://api.github.com/repos/${REPO}/tags?per_page=100" \
      | python3 -c 'import json,sys; print("\n".join(t["name"] for t in json.load(sys.stdin)))')"
  fi

  printf '%s\n' "$raw" | python3 -c '
import re, sys
tags = []
for line in sys.stdin:
    name = line.strip()
    m = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)", name)
    if m:
        tags.append(((int(m.group(1)), int(m.group(2)), int(m.group(3))), name))
if tags:
    tags.sort(key=lambda x: x[0], reverse=True)
    print(tags[0][1])
'
}

tag="${BEEP_OMARCHY_TAG:-}"
if [[ -z "$tag" ]]; then
  tag="$(resolve_latest_tag)"
fi
[[ -n "$tag" ]] || { ui_err "Could not resolve latest vX.Y.Z tag for ${REPO}"; exit 1; }

tarball="${work}/source.tar.gz"
if $use_gh; then
  ui_spin "Downloading ${REPO}@${tag} source" sh -c 'gh api "repos/$1/tarball/$2" > "$3"' _ "$REPO" "$tag" "$tarball"
else
  ui_spin "Downloading ${REPO}@${tag} source" \
    curl -fsSL -o "$tarball" "https://github.com/${REPO}/archive/refs/tags/${tag}.tar.gz"
fi

mkdir -p "${work}/src"
if tar --version 2>/dev/null | grep -qi gnu; then
  tar -xzf "$tarball" -C "${work}/src" --strip-components=1 --wildcards '*/plugins/omarchy/*'
else
  tar -xzf "$tarball" -C "${work}/src" --strip-components=1 '*/plugins/omarchy/*'
fi

staged="${work}/src/plugins/omarchy"
[[ -f "${staged}/manifest.json" ]] || { ui_err "plugins/omarchy/manifest.json not found in ${tag}"; exit 1; }
printf '%s\n' "$tag" > "${staged}/VERSION"

ui_step "Installing to ${DEST}"
mkdir -p "$(dirname "$DEST")"
rm -rf "${DEST}.new"
cp -R "$staged" "${DEST}.new"
rm -rf "$DEST"
mv "${DEST}.new" "$DEST"

"${ROOT_DIR}/scripts/omarchy-plugin.sh" "$DEST"
ui_ok "Installed Beep Omarchy plugin ${tag} (run 'mise run omarchy:install' to switch back to checkout)"
