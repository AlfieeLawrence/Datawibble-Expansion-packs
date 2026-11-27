#!/usr/bin/env bash
# Bundle built images into DataWibble .dwpack files (schema_version 1).
#   scripts/bundle.sh [all | <id>...]   -> dist/<id>-<version>${DWPACK_SUFFIX}.dwpack
# Layout (accepted by the 1.4.0 API upload/server browse and by install.sh --with-bundle):
#   outer: zstd-compressed tar (install.sh pipes it through `zstd -d`)
#     pack.json            the pack's metadata, size_bytes = measured image size
#     manifest.json        {"schema_version": 1, "packs": [<pack.json>]}
#     <id>.tar.zst         docker save of kernel-<id>:<version>, zstd -19
#     <id>.tar.zst.sha256  sha256 of the above
# Env: DWPACK_SUFFIX (e.g. -linux-arm64), ZSTD_LEVEL (default 19), MAX_ASSET_BYTES (default 2 GiB - 1 MiB, GitHub's release limit)
source "$(dirname "$0")/lib.sh"
docker_ready
mapfile -t PACKS < <(resolve_packs "$@")
LEVEL="${ZSTD_LEVEL:-19}"
MAX="${MAX_ASSET_BYTES:-2146435072}"
mkdir -p "$DIST"
for id in "${PACKS[@]}"; do
  ref="$(image_ref "$id")"
  ver="$(pack_field "$id" version)"
  docker image inspect "$ref" >/dev/null 2>&1 || die "$ref is not built; run scripts/build.sh $id"
  work="$(native "$(mktemp -d "${TMPDIR:-/tmp}/dwpack-$id.XXXXXX")")"
  trap 'rm -rf "$work"' EXIT
  log "saving $ref"
  docker save "$ref" | zstd_run -q "-$LEVEL" -T0 -c > "$work/$id.tar.zst"
  echo "$(sha256_of "$work/$id.tar.zst")  $id.tar.zst" > "$work/$id.tar.zst.sha256"
  size="$(docker image inspect -f '{{.Size}}' "$ref")"
  py - "$ROOT/packs/$id/pack.json" "$work" "$size" <<'PY'
import json, sys
from pathlib import Path
src, work, size = Path(sys.argv[1]), Path(sys.argv[2]), int(sys.argv[3])
pack = json.loads(src.read_text(encoding="utf-8"))
pack["size_bytes"] = size
(work / "pack.json").write_text(json.dumps(pack, indent=2) + "\n", encoding="utf-8")
(work / "manifest.json").write_text(json.dumps({"schema_version": 1, "packs": [pack]}, indent=2) + "\n", encoding="utf-8")
PY
  out="$DIST/$id-$ver${DWPACK_SUFFIX:-}.dwpack"
  ( cd "$work" && tar -cf - pack.json manifest.json "$id.tar.zst" "$id.tar.zst.sha256" ) | zstd_run -q -1 -T0 -c > "$out.tmp"
  mv -f "$out.tmp" "$out"
  echo "$(sha256_of "$out")  $(basename "$out")" > "$out.sha256"
  bytes="$(file_size "$out")"
  [ "$bytes" -lt "$MAX" ] || die "$out is $bytes bytes, over the $MAX byte release-asset limit"
  rm -rf "$work"; trap - EXIT
  log "wrote $out ($bytes bytes; image $size bytes)"
done
