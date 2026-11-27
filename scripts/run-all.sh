#!/usr/bin/env bash
# Build, smoke-test and bundle packs one by one, logging each step to .logs/<step>-<id>.log
# and carrying on after a failure. Prints a summary line per pack.
#   scripts/run-all.sh [all | <id>...]          STEPS="build smoke bundle" (default)
source "$(dirname "$0")/lib.sh"
mapfile -t PACKS < <(resolve_packs "$@")
cd "$ROOT"
mkdir -p .logs
steps="${STEPS:-build smoke bundle}"
fail=0
for id in "${PACKS[@]}"; do
  line="$id:"
  for step in $steps; do
    if bash "scripts/$step.sh" "$id" > ".logs/$step-$id.log" 2>&1; then
      line+=" $step=ok"
    else
      line+=" $step=FAIL"; fail=1; break
    fi
  done
  echo "$line"
done
exit $fail
