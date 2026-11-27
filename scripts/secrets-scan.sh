#!/usr/bin/env bash
# Look for credentials before anything is pushed.
#   scripts/secrets-scan.sh          pattern scan of tracked + untracked files
#   GITLEAKS=1 scripts/secrets-scan.sh   also run gitleaks (in Docker) over the git history
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
PATTERNS=(
  'gh[pousr]_[A-Za-z0-9]{30,}'
  'github_pat_[A-Za-z0-9_]{40,}'
  'AKIA[0-9A-Z]{16}'
  'ASIA[0-9A-Z]{16}'
  '-----BEGIN [A-Z ]*PRIVATE KEY-----'
  'xox[abposr]-[A-Za-z0-9-]{10,}'
  'sk-[A-Za-z0-9]{32,}'
  'AIza[0-9A-Za-z_-]{35}'
  'eyJ[A-Za-z0-9_-]{8,}\.eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}'
  '(password|passwd|secret|api[_-]?key)[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"' ]{8,}'
)
# The smoke tests use one obviously fake JWT-shaped token; allow exactly that one.
FAKE='eyJhbGciOiJIUzI1NiJ9.eyJzY29wZSI6Imtlcm5lbCJ9.c21va2UtdGVzdC1vbmx5'
files="$(git ls-files -co --exclude-standard -- . ':(exclude)scripts/secrets-scan.sh' 2>/dev/null || find . -type f -not -path './.git/*' -not -path './dist/*')"
hits=0
for pat in "${PATTERNS[@]}"; do
  out="$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 grep -nIiE -- "$pat" 2>/dev/null | grep -v -- "$FAKE" || true)"
  if [ -n "$out" ]; then echo "SECRET? pattern '$pat':"; printf '%s\n' "$out" | sed 's/^/  /'; hits=$((hits+1)); fi
done
if [ "${GITLEAKS:-0}" = 1 ]; then
  docker_ready
  src="$ROOT"; command -v cygpath >/dev/null 2>&1 && src="$(cygpath -m "$ROOT")"
  docker run --rm -v "$src:/repo" zricethezav/gitleaks:v8.30.1 detect --source /repo --config /repo/.gitleaks.toml --redact --no-banner \
    || hits=$((hits+1))
fi
if [ "$hits" -gt 0 ]; then echo "secrets scan FAILED"; exit 1; fi
echo "secrets scan passed"
