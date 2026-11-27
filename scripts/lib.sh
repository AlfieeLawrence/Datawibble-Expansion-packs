#!/usr/bin/env bash
# Shared helpers for the pack scripts. Works in Git Bash (Windows + Docker Desktop),
# macOS and Linux.
set -euo pipefail
export BUILDX_NO_DEFAULT_ATTESTATIONS=1

# Git Bash rewrites /unix/paths in arguments to Windows paths; docker needs them as-is.
export MSYS_NO_PATHCONV=1
export MSYS2_ARG_CONV_EXCL='*'

# Paths handed to python/docker must be native on Windows (C:/...), which also work in bash.
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
ROOT="$(native "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)")"
DIST="$(native "${DIST:-$ROOT/dist}")"
BASE_TAG="${BASE_TAG:-dwpack-base:local}"
TOOLS_TAG="${TOOLS_TAG:-dwpack-tools:local}"

die() { echo "error: $*" >&2; exit 1; }
log() { echo "==> $*" >&2; }

# A python that can run the stdlib-only helper scripts.
py() {
  if command -v python3 >/dev/null 2>&1 && python3 -c 'import sys' >/dev/null 2>&1; then python3 "$@"
  elif command -v python >/dev/null 2>&1; then python "$@"
  else die "python 3 is needed on the host for the helper scripts"; fi
}

docker_ready() {
  docker info >/dev/null 2>&1 || die "Docker is not running. Start Docker Desktop (or the docker daemon) and retry."
}

all_packs() {
  local d
  for d in "$ROOT"/packs/*/; do
    [ -f "$d/pack.json" ] && basename "$d"
  done
}

# Expand "all" / empty into every pack id; validate names.
resolve_packs() {
  if [ $# -eq 0 ] || [ "${1:-}" = "all" ]; then all_packs; return; fi
  local id
  for id in "$@"; do
    [ -f "$ROOT/packs/$id/pack.json" ] || die "unknown pack '$id' (no packs/$id/pack.json)"
    echo "$id"
  done
}

pack_field() {  # pack_field <id> <field>
  py - "$ROOT/packs/$1/pack.json" "$2" <<'PY'
import json, sys
v = json.load(open(sys.argv[1], encoding="utf-8"))[sys.argv[2]]
print(v if isinstance(v, str) else json.dumps(v))
PY
}

image_ref() { pack_field "$1" image_tag; }

# zstd on the host if present, otherwise inside the small tools image (Windows has no zstd).
zstd_run() {
  if command -v zstd >/dev/null 2>&1; then zstd "$@"
  else
    docker image inspect "$TOOLS_TAG" >/dev/null 2>&1 || build_tools
    docker run --rm -i "$TOOLS_TAG" zstd "$@"
  fi
}

build_tools() {
  log "building helper image $TOOLS_TAG (zstd for hosts without it)"
  docker build -q -t "$TOOLS_TAG" -f "$ROOT/common/tools.Dockerfile" "$ROOT/common" >/dev/null
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
  else shasum -a 256 "$1" | awk '{print $1}'; fi
}

file_size() { wc -c <"$1" | tr -d ' '; }
