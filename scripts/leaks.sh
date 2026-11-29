#!/usr/bin/env bash
# Fail if anything in this repo looks like DataWibble platform internals, a private
# prototype pattern, or a local path. See LEAKS.md for why each pattern matters.
#   scripts/leaks.sh            check tracked + untracked (not ignored) files
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
PATTERNS=(
  '/api/auth/login'                 # packs never log in with a password
  'DW_USER'                         # old prototype login variable
  'local/datawibble'                # platform image names
  'datawibble/jupyter'
  'datawibble-ext/'
  '^FROM[[:space:]].*datawibble'    # never build FROM a platform image
  'license\.lic'                    # licence files
  '[Nn]uitka'                       # platform binary protection
  'dw_sdk'                          # platform SDK
  'apps[./]api'                     # platform source tree
  'control_models'
  'packages/connectors'
  'docker-broker'
  'services/jupyter'
  'broker_secret'
  'NOTEBOOK_PACK_IMAGE'
  'BEGIN [A-Z ]*PRIVATE KEY'
  'C:\\\\Users\\\\'                 # local Windows paths
  'C:/Users/'
  '/Users/[a-z]'
  'datawibble extensions'           # the private prototype folder
  'DW-umbrel'
  'secrets\.env'
)
# These files document the patterns themselves.
EXCLUDE=':(exclude)scripts/leaks.sh :(exclude)LEAKS.md'
files="$(git ls-files -co --exclude-standard -- . $EXCLUDE 2>/dev/null || true)"
[ -n "$files" ] || files="$(find . -type f -not -path './.git/*' -not -path './dist/*' -not -name leaks.sh -not -name LEAKS.md)"
hits=0
for pat in "${PATTERNS[@]}"; do
  pat="${pat%%[[:space:]]#*}"
  out="$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 grep -nIE -- "$pat" 2>/dev/null || true)"
  if [ -n "$out" ]; then
    echo "LEAK pattern '$pat':"; printf '%s\n' "$out" | sed 's/^/  /'
    hits=$((hits + 1))
  fi
done
# Pack images must not be built FROM anything but public bases / our own stages.
resolve_arg() {  # resolve_arg <dockerfile> <image>: expand ${ARG} from the ARG defaults
  local df="$1" img="$2" name val
  while [[ "$img" =~ \$\{([A-Za-z_][A-Za-z0-9_]*)\} ]]; do
    name="${BASH_REMATCH[1]}"
    val="$(sed -nE "s/^ARG[[:space:]]+$name=\"?([^\"]*)\"?[[:space:]]*$/\1/p" "$df" | head -n1)"
    [ -n "$val" ] || { echo "$img"; return; }
    img="${img//\$\{$name\}/$val}"
  done
  echo "$img"
}
while IFS= read -r df; do
  while read -r _ img _rest; do
    [ "${img#--platform=}" = "$img" ] || read -r img _rest <<< "$_rest"
    img="$(resolve_arg "$df" "$img")"
    # A per-arch stage choice (FROM name-${TARGETARCH}) must name a stage for every arch we build.
    if [[ "$img" == *'${TARGETARCH}'* ]]; then
      for arch in amd64 arm64; do
        stage="${img//\$\{TARGETARCH\}/$arch}"
        grep -qiE "^FROM[[:space:]]+.*[[:space:]]AS[[:space:]]+$stage\b" "$df" || { echo "LEAK $df: FROM $img has no $stage stage"; hits=$((hits+1)); }
      done
      continue
    fi
    case "$img" in
      dwbase|scratch|*:*|*@sha256:*) ;;
      *) grep -qiE "^FROM[[:space:]]+.*[[:space:]]AS[[:space:]]+$img\b" "$df" || { echo "LEAK $df: FROM $img is not pinned"; hits=$((hits+1)); } ;;
    esac
  done < <(grep -iE '^FROM[[:space:]]' "$df")
done < <(printf '%s\n' "$files" | grep -E '(^|/)(Dockerfile|[^/]*\.Dockerfile)$' || true)
if [ "$hits" -gt 0 ]; then echo "leaks check FAILED ($hits pattern(s))"; exit 1; fi
echo "leaks check passed ($(printf '%s\n' "$files" | wc -l | tr -d ' ') files)"
