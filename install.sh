#!/bin/sh
# Beep CLI installer.
#   curl -fsSL https://raw.githubusercontent.com/yuler/beep/main/install.sh | sh
# Installs the beep CLI into ~/.local/bin. Re-running upgrades in place.
# Env:
#   BEEP_VERSION=X.Y.Z           pins a release version (default: latest)
#   BEEP_INSTALL_DIR=/some/path  overrides install dir (default: ~/.local/bin)
#   BEEP_REPO=owner/name         overrides GitHub repo (default: yuler/beep)
set -eu

REPO=${BEEP_REPO:-yuler/beep}
BIN_NAME=beep
BIN_DIR=${BEEP_INSTALL_DIR:-$HOME/.local/bin}

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_BOLD=$(printf '\033[1m')
  C_DIM=$(printf '\033[2m')
  C_GREEN=$(printf '\033[32m')
  C_CYAN=$(printf '\033[36m')
  C_RESET=$(printf '\033[0m')
else
  C_BOLD=""
  C_DIM=""
  C_GREEN=""
  C_CYAN=""
  C_RESET=""
fi

if [ -t 2 ] && [ -z "${NO_COLOR:-}" ]; then
  E_DIM=$(printf '\033[2m')
  E_RED=$(printf '\033[31m')
  E_YELLOW=$(printf '\033[33m')
  E_CYAN=$(printf '\033[36m')
  E_RESET=$(printf '\033[0m')
else
  E_DIM=""
  E_RED=""
  E_YELLOW=""
  E_CYAN=""
  E_RESET=""
fi

step() { printf '%s==>%s %s%s%s\n' "${C_CYAN}${C_BOLD}" "$C_RESET" "$C_BOLD" "$*" "$C_RESET"; }
info() { printf '    %s%s%s\n' "$C_DIM" "$*" "$C_RESET"; }
ok() { printf '%s✓%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%s⚠%s %s\n' "$E_YELLOW" "$E_RESET" "$*" >&2; }
die() { printf '%s✗%s beep install: %s\n' "$E_RED" "$E_RESET" "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "required command not found: $1"; }

tmp=""
dl_pid=""
cleanup() {
  if [ -n "$dl_pid" ]; then
    kill "$dl_pid" 2>/dev/null || true
    if [ -t 2 ]; then printf '\r\033[K' >&2; fi
  fi
  if [ -n "$tmp" ]; then rm -rf "$tmp"; fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM

need curl

raw_os=$(uname -s)
case $raw_os in
  Darwin)
    os=darwin
    os_label=macOS
    ;;
  Linux)
    os=linux
    os_label=Linux
    ;;
  MINGW* | MSYS* | CYGWIN* | Windows_NT)
    os=windows
    os_label=Windows
    ;;
  *) die "unsupported OS: $raw_os (supported: macOS, Linux, Windows)" ;;
esac

raw_arch=$(uname -m)
case $raw_arch in
  x86_64 | amd64) arch=amd64 ;;
  aarch64 | arm64 | armv8*) arch=arm64 ;;
  *) die "unsupported architecture: $raw_arch (supported: x86_64, arm64)" ;;
esac
platform_label="$os_label ($arch)"

ext=tar.gz
bin_file=$BIN_NAME
if [ "$os" = "windows" ]; then
  ext=zip
  bin_file=${BIN_NAME}.exe
  need unzip
else
  need tar
fi

resolve_latest_tag() {
  redirect_url=$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest" 2>/dev/null || true)
  tag=${redirect_url##*/}
  if [ -n "$tag" ] && [ "$tag" != "latest" ]; then
    printf '%s\n' "$tag"
    return
  fi

  api_body=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null || true)
  tag=$(printf '%s\n' "$api_body" | sed -n 's/^ *"tag_name": *"\([^"]*\)".*/\1/p' | head -n 1)
  [ -n "$tag" ] || die "could not resolve latest release for $REPO (set BEEP_VERSION=vX.Y.Z manually)"
  printf '%s\n' "$tag"
}

req_version=${BEEP_VERSION:-}
if [ -z "$req_version" ] || [ "$req_version" = "latest" ]; then
  step "Checking latest beep release..."
  info "Source: https://github.com/$REPO/releases/latest"
  tag=$(resolve_latest_tag)
else
  case $req_version in
    v*) tag=$req_version ;;
    *) tag=v$req_version ;;
  esac
fi

version=${tag#v}
asset="${BIN_NAME}_${version}_${os}_${arch}.${ext}"
base_url="https://github.com/$REPO/releases/download/$tag"
asset_url="$base_url/$asset"
sums_url="$base_url/checksums.txt"

step "Installing beep v$version for $platform_label"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/beep-install.XXXXXX")

fetch_quiet() {
  curl -fsSL -o "$tmp/$2" "$1" || die "download failed: $1"
}

term_cols() {
  cols=""
  case ${COLUMNS:-} in
    '' | *[!0-9]*) ;;
    *) [ "$COLUMNS" -gt 0 ] && cols=$COLUMNS ;;
  esac
  if [ -z "$cols" ] && [ -r /dev/tty ]; then
    cols=$(stty size </dev/tty 2>/dev/null | awk '{ print $2 }') || cols=""
  fi
  if [ -z "$cols" ] && command -v tput >/dev/null 2>&1; then
    cols=$(tput cols 2>/dev/null) || cols=""
  fi
  case $cols in
    '' | *[!0-9]*) cols=80 ;;
    *) [ "$cols" -gt 0 ] || cols=80 ;;
  esac
  printf '%s\n' "$cols"
}

header_content_length() {
  [ -r "$1" ] || { printf '0\n'; return; }
  LC_ALL=C awk '
    { sub(/\r$/, "") }
    /^HTTP\// { ok = ($2 ~ /^2/); cl = 0; next }
    ok && /^[Cc][Oo][Nn][Tt][Ee][Nn][Tt]-[Ll][Ee][Nn][Gg][Tt][Hh]:/ { cl = $2 + 0 }
    END { print cl + 0 }
  ' "$1"
}

render_progress() {
  LC_ALL=C awk \
    -v dl="$1" -v tot="$2" -v delta="$3" -v span="$4" -v tick="$5" -v cols="$6" \
    -v c_cyan="$E_CYAN" -v c_dim="$E_DIM" -v c_reset="$E_RESET" '
    function fmt_bytes(b) {
      if (b >= 1073741824) return sprintf("%.1f GB", b / 1073741824)
      if (b >= 1048576) return sprintf("%.1f MB", b / 1048576)
      if (b >= 1024) return sprintf("%.1f KB", b / 1024)
      return sprintf("%d B", b)
    }
    function fmt_pair(d, t) {
      if (t >= 1073741824) return sprintf("%.1f/%.1f GB", d / 1073741824, t / 1073741824)
      if (t >= 1048576) return sprintf("%.1f/%.1f MB", d / 1048576, t / 1048576)
      if (t >= 1024) return sprintf("%.1f/%.1f KB", d / 1024, t / 1024)
      return sprintf("%d/%d B", d, t)
    }
    function fmt_speed(s) {
      if (s >= 1048576) return sprintf("%.1f MB/s", s / 1048576)
      if (s >= 10240) return sprintf("%.0f KB/s", s / 1024)
      if (s >= 1024) return sprintf("%.1f KB/s", s / 1024)
      return sprintf("%d B/s", s)
    }
    function fmt_eta(sec) {
      if (sec < 0) sec = 0
      if (sec >= 3600) return sprintf("%dh%02dm", int(sec / 3600), int((sec % 3600) / 60))
      if (sec >= 60) return sprintf("%dm%02ds", int(sec / 60), sec % 60)
      return sprintf("%ds", sec)
    }
    function repeat(ch, n,    out, i) {
      out = ""
      for (i = 0; i < n; i++) out = out ch
      return out
    }
    BEGIN {
      max_w = cols - 1
      if (max_w < 12) max_w = 12
      speed = (span > 0 && delta > 0) ? (delta / span) : 0
      if (tot <= 0) {
        split("⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏", sp, " ")
        frame = sp[(tick % 10) + 1]
        if (dl <= 0) {
          txt = "Connecting..."
          if (6 + length(txt) > max_w) txt = substr(txt, 1, max_w - 6)
          printf "\r\033[K    %s%s%s %s%s%s", c_cyan, frame, c_reset, c_dim, txt, c_reset
        } else {
          sz = fmt_bytes(dl)
          spd = fmt_speed(speed)
          body = sz "  " spd
          if (6 + length(body) > max_w) body = sz
          if (6 + length(body) > max_w) body = substr(body, 1, max_w - 6)
          printf "\r\033[K    %s%s%s %s", c_cyan, frame, c_reset, body
        }
        exit
      }

      if (dl > tot) dl = tot
      pct = int((dl * 100) / tot)
      if (pct > 100) pct = 100
      pct_s = sprintf("%3d%%", pct)
      pair_s = fmt_pair(dl, tot)
      spd_s = fmt_speed(speed)
      eta_s = (speed > 0 && dl < tot) ? ("  ETA " fmt_eta(int((tot - dl) / speed + 0.999))) : ""

      meta = pct_s "  " pair_s "  " spd_s eta_s
      avail = max_w - 7 - length(meta)
      if (avail < 6 && eta_s != "") {
        meta = pct_s "  " pair_s "  " spd_s
        avail = max_w - 7 - length(meta)
      }
      if (avail >= 6) {
        bar_w = (avail > 20) ? 20 : avail
        filled = int((dl * bar_w) / tot)
        if (filled > bar_w) filled = bar_w
        bar = c_cyan repeat("█", filled) c_dim repeat("░", bar_w - filled) c_reset
        printf "\r\033[K    [%s] %s", bar, meta
      } else {
        plain = pct_s "  " pair_s "  " spd_s
        if (4 + length(plain) > max_w) plain = pct_s "  " spd_s
        if (4 + length(plain) > max_w) plain = substr(plain, 1, max_w - 4)
        printf "\r\033[K    %s", plain
      }
    }
  ' >&2
}

format_download_summary() {
  LC_ALL=C awk -v b="$1" -v sec="$2" -v spd="$3" '
    function fmt_bytes(v) {
      if (v >= 1073741824) return sprintf("%.1f GB", v / 1073741824)
      if (v >= 1048576) return sprintf("%.1f MB", v / 1048576)
      if (v >= 1024) return sprintf("%.1f KB", v / 1024)
      return sprintf("%d B", v)
    }
    function fmt_speed(s) {
      if (s >= 1048576) return sprintf("%.1f MB/s", s / 1048576)
      if (s >= 10240) return sprintf("%.0f KB/s", s / 1024)
      if (s >= 1024) return sprintf("%.1f KB/s", s / 1024)
      return sprintf("%d B/s", s)
    }
    function fmt_time(t) {
      if (t >= 60) return sprintf("%dm%02ds", int(t / 60), int(t) % 60)
      return sprintf("%.1fs", t)
    }
    BEGIN {
      printf "%s in %s, %s\n", fmt_bytes(b + 0), fmt_time(sec + 0), fmt_speed(spd + 0)
    }
  '
}

fetch_progress() {
  out_file="$tmp/$2"
  hdr_file="$tmp/$2.headers"
  stat_file="$tmp/$2.stats"
  err_file="$tmp/$2.err"
  : >"$hdr_file"
  : >"$stat_file"
  : >"$err_file"

  if [ -t 2 ]; then
    LC_ALL=C curl -fsSL -D "$hdr_file" -o "$out_file" \
      -w '%{size_download} %{time_total} %{speed_download}\n' \
      "$1" >"$stat_file" 2>"$err_file" &
    dl_pid=$!

    poll=0.2
    tick=0
    w0=0; w1=0; w2=0; w3=0; w4=0
    while kill -0 "$dl_pid" 2>/dev/null; do
      if [ -f "$out_file" ]; then
        dl=$(wc -c <"$out_file" | awk '{ print $1 }')
      else
        dl=0
      fi
      tot=$(header_content_length "$hdr_file")
      slot=$((tick % 5))
      if [ "$tick" -eq 0 ]; then
        oldest=$dl
        span_ticks=0
      elif [ "$tick" -lt 5 ]; then
        oldest=$w0
        span_ticks=$tick
      else
        case $slot in
          0) oldest=$w0 ;;
          1) oldest=$w1 ;;
          2) oldest=$w2 ;;
          3) oldest=$w3 ;;
          4) oldest=$w4 ;;
        esac
        span_ticks=5
      fi
      case $slot in
        0) w0=$dl ;;
        1) w1=$dl ;;
        2) w2=$dl ;;
        3) w3=$dl ;;
        4) w4=$dl ;;
      esac
      delta=$((dl - oldest))
      span_sec=$(LC_ALL=C awk -v n="$span_ticks" -v p="$poll" 'BEGIN { printf "%.3f", n * p }')
      cols=$(term_cols)
      render_progress "$dl" "$tot" "$delta" "$span_sec" "$tick" "$cols"
      tick=$((tick + 1))
      if ! sleep "$poll" 2>/dev/null; then
        poll=1
        sleep 1
      fi
    done

    rc=0
    wait "$dl_pid" || rc=$?
    dl_pid=""
    printf '\r\033[K' >&2
  else
    rc=0
    LC_ALL=C curl -fsSL -o "$out_file" \
      -w '%{size_download} %{time_total} %{speed_download}\n' \
      "$1" >"$stat_file" 2>"$err_file" || rc=$?
  fi

  if [ "$rc" -ne 0 ]; then
    [ -s "$err_file" ] && cat "$err_file" >&2
    die "download failed: $1"
  fi

  read -r dl_bytes dl_time dl_speed <"$stat_file" || { dl_bytes=0; dl_time=0; dl_speed=0; }
  summary=$(format_download_summary "${dl_bytes:-0}" "${dl_time:-0}" "${dl_speed:-0}")
  ok "Downloaded $2 ($summary)"
}

verify() {
  step "Verifying SHA256 checksum"
  expected=$(awk -v f="$1" '$2 == f || $2 == "*" f { print $1; exit }' "$tmp/checksums.txt")
  [ -n "$expected" ] || die "$1 is not listed in checksums.txt"
  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$tmp/$1" | awk '{ print $1 }')
  elif command -v shasum >/dev/null 2>&1; then
    actual=$(shasum -a 256 "$tmp/$1" | awk '{ print $1 }')
  elif command -v openssl >/dev/null 2>&1; then
    actual=$(openssl dgst -sha256 "$tmp/$1" | awk '{ print $NF }')
  else
    die "sha256sum, shasum, or openssl is required to verify the download"
  fi
  [ "$actual" = "$expected" ] || die "checksum mismatch for $1 (expected $expected, got $actual)"
  ok "SHA256 verified ($(printf '%.12s' "$actual")...)"
}

step "Downloading $asset"
info "URL: $asset_url"
fetch_quiet "$sums_url" checksums.txt
fetch_progress "$asset_url" "$asset"
verify "$asset"

step "Installing $BIN_NAME to $BIN_DIR/$bin_file"
if [ "$ext" = "tar.gz" ]; then
  tar -xzf "$tmp/$asset" -C "$tmp"
else
  unzip -q -o "$tmp/$asset" -d "$tmp"
fi
[ -f "$tmp/$bin_file" ] || die "extracted archive did not contain $bin_file"

mkdir -p "$BIN_DIR"
chmod 755 "$tmp/$bin_file"
mv -f "$tmp/$bin_file" "$BIN_DIR/$bin_file"
ok "Installed $BIN_DIR/$bin_file"

installed_version=$("$BIN_DIR/$bin_file" version 2>/dev/null | head -n 1 || printf '%s %s' "$BIN_NAME" "$tag")
printf '\n'
ok "beep installation complete ($installed_version)"
info "CLI:  $BIN_DIR/$bin_file"
info "Next: run  beep --help"

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    printf '\n'
    warn "$BIN_DIR is not on your PATH. Add this to your shell profile:"
    printf '  export PATH="%s:$PATH"\n' "$BIN_DIR" >&2
    ;;
esac
