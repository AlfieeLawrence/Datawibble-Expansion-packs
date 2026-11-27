#!/usr/bin/env bash
# Print a JSON array of the packs a change touches (for the CI matrix).
#   scripts/changed-packs.sh <base-ref> [<head-ref>]   (base empty/all-zero -> every pack)
# Shared inputs (common/, scripts/, tests/, docker-bake.hcl, workflows) rebuild every pack.
# Cross-pack client reuse: typescript+webdev use packs/javascript/client,
# webdev uses packs/php/client, scala uses packs/java/client.
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
base="${1:-}"; head="${2:-HEAD}"
mapfile -t ALL < <(all_packs)
emit() { py -c 'import json,sys; print(json.dumps(sorted(set(sys.argv[1:]))))' "$@"; }
if [ -z "$base" ] || [[ "$base" =~ ^0+$ ]] || ! git cat-file -e "$base^{commit}" 2>/dev/null; then
  emit "${ALL[@]}"; exit 0
fi
mapfile -t FILES < <(git diff --name-only "$base" "$head")
picked=()
for f in "${FILES[@]}"; do
  case "$f" in
    common/*|scripts/*|tests/*|docker-bake.hcl|.github/workflows/*) emit "${ALL[@]}"; exit 0 ;;
    packs/javascript/client/*) picked+=(javascript typescript webdev) ;;
    packs/php/client/*) picked+=(php webdev) ;;
    packs/java/client/*) picked+=(java scala) ;;
    packs/*/*) id="${f#packs/}"; id="${id%%/*}"; [ -f "packs/$id/pack.json" ] && picked+=("$id") ;;
  esac
done
emit "${picked[@]}"
