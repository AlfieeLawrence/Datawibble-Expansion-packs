#!/usr/bin/env bash
# Record measured sizes of built images and bundled .dwpack files into SIZE.md.
#   scripts/measure.sh [all | <id>...]
# Image size = `docker image inspect .Size` (what `docker load` unpacks on a node).
# .dwpack size = bytes on disk of dist/<id>-<version>.dwpack. Nothing is estimated:
# a pack that has not been built or bundled is listed as "not built".
source "$(dirname "$0")/lib.sh"
docker_ready
mapfile -t PACKS < <(resolve_packs "$@")
rows="$(native "$(mktemp)")"
for id in "${PACKS[@]}"; do
  ref="$(image_ref "$id")"; ver="$(pack_field "$id" version)"
  img=""; arch=""
  if docker image inspect "$ref" >/dev/null 2>&1; then
    img="$(docker image inspect -f '{{.Size}}' "$ref")"
    arch="$(docker image inspect -f '{{.Os}}/{{.Architecture}}' "$ref")"
  fi
  f="$DIST/$id-$ver.dwpack"; pk=""
  [ -f "$f" ] && pk="$(file_size "$f")"
  smoke="not run"
  if [ -f "$DIST/smoke/$id.json" ]; then
    smoke="$(py -c 'import json,sys; d=json.load(open(sys.argv[1])); print("pass" if d.get("ok") else "FAIL")' "$DIST/smoke/$id.json" 2>/dev/null || echo "FAIL")"
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$ref" "$img" "$pk" "$arch" "$smoke" >> "$rows"
done
py - "$rows" "$ROOT/SIZE.md" <<'PY'
import datetime, sys
from pathlib import Path
rows = [l.split("\t") for l in Path(sys.argv[1]).read_text().splitlines() if l.strip()]
def human(n):
    if not n:
        return "not built"
    n = int(n)
    for unit in ("B", "KiB", "MiB", "GiB"):
        if n < 1024 or unit == "GiB":
            return f"{n:.0f} {unit}" if unit == "B" else f"{n:.1f} {unit}"
        n /= 1024
dest = Path(sys.argv[2])
old = dest.read_text(encoding="utf-8") if dest.exists() else ""
notes = old.split("<!-- notes -->", 1)[1] if "<!-- notes -->" in old else "\n"
lines = [
    "# Measured pack sizes",
    "",
    f"Measured by `scripts/measure.sh` on {datetime.datetime.now().astimezone():%Y-%m-%d %H:%M %Z}. "
    "Image = `docker image inspect .Size` (unpacked on a node); .dwpack = file on disk "
    "(zstd -19 image inside). Numbers are measured, never estimated.",
    "",
    "| Pack | Image tag | Platform | Image size | .dwpack size | Smoke test |",
    "| --- | --- | --- | ---: | ---: | --- |",
]
for pid, ref, img, pk, arch, smoke in rows:
    lines.append(f"| {pid} | `{ref}` | {arch or '-'} | {human(img)} | {human(pk)} | {smoke} |")
lines.append("")
lines.append("<!-- notes -->" + notes)
dest.write_text("\n".join(lines), encoding="utf-8")
print(dest)
PY
rm -f "$rows"
