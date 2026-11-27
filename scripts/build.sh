#!/usr/bin/env bash
# Build pack images with docker buildx bake.
#   scripts/build.sh [all | <id>...]            build for this machine and load into Docker
#   PLATFORMS=linux/amd64,linux/arm64 scripts/build.sh <id>   multi-arch (needs --push or OUTPUT)
# Env: PLATFORMS (default: this machine), CACHE_FROM / CACHE_TO (e.g. type=gha,scope=r),
#      OUTPUT (default: type=docker, i.e. --load), NO_CACHE=1
source "$(dirname "$0")/lib.sh"
docker_ready
mapfile -t PACKS < <(resolve_packs "$@")
cd "$ROOT"
for id in "${PACKS[@]}"; do
  ref="$(image_ref "$id")"
  log "building $ref"
  args=(buildx bake -f docker-bake.hcl "$id" --set "$id.tags=$ref"
        --set "$id.labels.org.opencontainers.image.version=$(pack_field "$id" version)")
  [ -n "${PLATFORMS:-}" ] && args+=(--set "$id.platform=$PLATFORMS" --set "base.platform=$PLATFORMS")
  [ -n "${CACHE_FROM:-}" ] && args+=(--set "$id.cache-from=$CACHE_FROM" --set "base.cache-from=${BASE_CACHE_FROM:-$CACHE_FROM}")
  [ -n "${CACHE_TO:-}" ] && args+=(--set "$id.cache-to=$CACHE_TO" --set "base.cache-to=${BASE_CACHE_TO:-$CACHE_TO}")
  [ "${NO_CACHE:-0}" = 1 ] && args+=(--no-cache)
  args+=(--set "$id.output=${OUTPUT:-type=docker}")
  docker "${args[@]}"
done
log "built: ${PACKS[*]}"
