#!/usr/bin/env bash
# Smoke-test pack images the way the DataWibble 1.4.0 sidecar host runs them.
#   scripts/smoke.sh [all | <id>...]
# For each pack:
#   1. `jupyter kernelspec list` in the image lists pack.json's kernel_spec (the install gate)
#   2. start the image like the platform does: uid from the image, cap-drop ALL,
#      no-new-privileges, 2 GiB memory, 512 pids, a named workspace volume at
#      /home/jovyan/work, API_URL + DW_TOKEN (+ DW_PASSWORD alias), and the generic
#      starter written into <workspace>/.dw/kernels/start-kernel.py
#   3. wait for the connection file, then over Jupyter (from inside the container,
#      like the platform's relay): kernel_info reply + hello-world cell
#   4. data round trip: Parquet smoke_in -> language shim -> Parquet smoke_out
#      -> ~temp push (mock API that only accepts the bearer token)
# Results: dist/smoke/<id>.json. Exit code 1 if any pack fails.
# Env: KEEP=1 keeps the container and volume for debugging.
source "$(dirname "$0")/lib.sh"
docker_ready
mapfile -t PACKS < <(resolve_packs "$@")
mkdir -p "$DIST/smoke"
NET="dwpack-smoke-net"
docker network inspect "$NET" >/dev/null 2>&1 || docker network create "$NET" >/dev/null
WS=/home/jovyan/work
TOKEN="eyJhbGciOiJIUzI1NiJ9.eyJzY29wZSI6Imtlcm5lbCJ9.c21va2UtdGVzdC1vbmx5"
FAILED=()

jq_py() { py -c "import json,sys; d=json.load(sys.stdin); print($1)"; }

smoke_one() {
  local id="$1" ref spec name vol ext started rc hello rt t0
  ref="$(image_ref "$id")"; spec="$(pack_field "$id" kernel_spec)"
  name="dwpack-smoke-$id"; vol="dwpack-smoke-$id"
  ext="$(py - "$ROOT/packs/$id/smoke" <<'PY'
import sys, pathlib
print(next(p.suffix for p in pathlib.Path(sys.argv[1]).glob("hello.*")))
PY
)"
  docker image inspect "$ref" >/dev/null 2>&1 || { echo '{"ok":false,"error":"image not built"}'; return 1; }
  docker rm -f "$name" >/dev/null 2>&1 || true
  docker volume rm -f "$vol" >/dev/null 2>&1 || true

  # 1. kernelspec gate (same command the platform runs before activating)
  local specs
  specs="$(docker run --rm --entrypoint "" "$ref" /bin/sh -c "jupyter kernelspec list" 2>&1 || true)"
  if ! printf '%s\n' "$specs" | awk '{print $1}' | grep -qx -- "$spec"; then
    py -c 'import json,sys; print(json.dumps({"ok": False, "stage": "kernelspec", "error": sys.argv[1]}))' "$specs"
    return 1
  fi

  # 2. workspace volume (initialised from the image's /home/jovyan/work, owned by uid 1000)
  docker volume create "$vol" >/dev/null
  local seed=(docker run --rm -i --entrypoint "" -v "$vol:$WS" "$ref")
  "${seed[@]}" sh -c "mkdir -p $WS/.dw/kernels $WS/.dw/smoke && cat > $WS/.dw/kernels/start-kernel.py" < "$ROOT/common/start-kernel.py"
  "${seed[@]}" sh -c "cat > $WS/.dw/smoke/client.py" < "$ROOT/tests/smoke_client.py"
  "${seed[@]}" sh -c "cat > $WS/.dw/smoke/mock_api.py" < "$ROOT/tests/mock_api.py"
  "${seed[@]}" sh -c "cat > $WS/.dw/smoke/check.py" < "$ROOT/tests/check_roundtrip.py"
  "${seed[@]}" sh -c "cat > $WS/.dw/smoke/hello$ext" < "$ROOT/packs/$id/smoke/hello$ext"
  "${seed[@]}" sh -c "cat > $WS/.dw/smoke/roundtrip$ext" < "$ROOT/packs/$id/smoke/roundtrip$ext"
  printf 'id,name,value\n1,alpha,1.5\n2,beta,2.5\n3,gamma,4.0\n' | "${seed[@]}" dw-exchange write smoke_in >/dev/null

  # 3. start exactly like pack_kernels._create_body
  t0=$(date +%s)
  docker run -d --name "$name" --network "$NET" \
    --cap-drop ALL --security-opt no-new-privileges:true --memory 2g --pids-limit 512 \
    -v "$vol:$WS" -w "$WS" \
    -e API_URL=http://127.0.0.1:18080 -e "DW_TOKEN=$TOKEN" -e "DW_PASSWORD=$TOKEN" \
    -e "DW_KERNEL_ADVERTISE_IP=$name" \
    "$ref" python "$WS/.dw/kernels/start-kernel.py" --kernel "$spec" --connection "$WS/.dw/kernels/$id/kernel.json" >/dev/null
  docker exec -d "$name" python "$WS/.dw/smoke/mock_api.py" 18080 "$TOKEN" "$WS/.dw/smoke/api.json"
  started=0
  for _ in $(seq 1 120); do
    if docker exec "$name" test -s "$WS/.dw/kernels/$id/kernel.json" 2>/dev/null; then started=1; break; fi
    docker inspect -f '{{.State.Running}}' "$name" 2>/dev/null | grep -q true || break
    sleep 0.5
  done
  if [ "$started" != 1 ]; then
    py -c 'import json,sys; print(json.dumps({"ok": False, "stage": "start", "error": sys.argv[1][-3000:]}))' "$(docker logs "$name" 2>&1)"
    return 1
  fi

  hello="$(docker exec "$name" python "$WS/.dw/smoke/client.py" "$WS/.dw/kernels/$id/kernel.json" "$WS/.dw/smoke/hello$ext" --timeout 600 2>&1 | tail -n 1)"
  local t_hello=$(( $(date +%s) - t0 ))
  rt="$(docker exec "$name" python "$WS/.dw/smoke/client.py" "$WS/.dw/kernels/$id/kernel.json" "$WS/.dw/smoke/roundtrip$ext" --timeout 900 2>&1 | tail -n 1)"
  local check
  check="$(docker exec "$name" python "$WS/.dw/smoke/check.py" "$WS/.dw/exchange/smoke_out.parquet" "$WS/.dw/smoke/api.json" 2>&1 | tail -n 1)"
  local logs; logs="$(docker logs "$name" 2>&1 | tail -n 40)"
  # On a failed hello, record what is running and retry once after 20 s, so a kernel
  # that was only slow to become responsive can be told apart from one that died.
  local debug=""
  if ! printf '%s' "$hello" | grep -q '"ok": true'; then
    sleep 20
    debug="$( { echo "--- processes"; docker exec "$name" sh -c 'for p in /proc/[0-9]*; do printf "%s %s\n" "${p#/proc/}" "$(tr "\0" " " < "$p/cmdline" 2>/dev/null | cut -c1-200)"; done' 2>&1;
               echo "--- retry hello after 20 s"; docker exec "$name" python "$WS/.dw/smoke/client.py" "$WS/.dw/kernels/$id/kernel.json" "$WS/.dw/smoke/hello$ext" --timeout 120 2>&1 | tail -n 3;
               echo "--- container log"; docker logs "$name" 2>&1 | tail -n 30; } | tail -c 6000)"
  fi
  py - "$id" "$hello" "$rt" "$check" "$t_hello" "$logs" "$debug" <<'PY'
import json, sys
pid, hello, rt, check, t_hello, logs, debug = sys.argv[1:8]
def parse(s):
    try:
        return json.loads(s)
    except Exception:
        return {"ok": False, "raw": s[-3000:]}
h, r, c = parse(hello), parse(rt), parse(check)
hello_ok = bool(h.get("ok")) and f"hello from {pid}" in (h.get("output") or "")
info = h.get("kernel_info") or {}
info_ok = bool(info.get("protocol_version") or info.get("implementation"))
ok = hello_ok and info_ok and bool(r.get("ok")) and "roundtrip ok" in (r.get("output") or "") and bool(c.get("ok"))
out = {"ok": ok, "pack": pid, "kernel_info_ok": info_ok, "hello_ok": hello_ok,
       "roundtrip_ok": bool(r.get("ok")) and bool(c.get("ok")), "seconds_to_first_output": int(t_hello),
       "hello": h, "roundtrip": r, "check": c}
if not ok:
    out["container_log_tail"] = logs[-3000:]
    if debug:
        out["debug"] = debug
print(json.dumps(out))
PY
}

cleanup() {
  [ "${KEEP:-0}" = 1 ] && return 0
  docker rm -f "dwpack-smoke-$1" >/dev/null 2>&1 || true
  docker volume rm -f "dwpack-smoke-$1" >/dev/null 2>&1 || true
}

for id in "${PACKS[@]}"; do
  log "smoke: $id"
  result="$(smoke_one "$id" || true)"
  result="$(printf '%s\n' "$result" | tail -n 1)"
  printf '%s\n' "$result" > "$DIST/smoke/$id.json"
  cleanup "$id"
  if printf '%s' "$result" | jq_py 'd.get("ok") is True' | grep -q True; then
    echo "PASS $id"
  else
    echo "FAIL $id  (details: dist/smoke/$id.json)"
    FAILED+=("$id")
  fi
done
[ "${KEEP:-0}" = 1 ] || docker network rm "$NET" >/dev/null 2>&1 || true
if [ ${#FAILED[@]} -gt 0 ]; then echo "failed: ${FAILED[*]}"; exit 1; fi
echo "all smoke tests passed"
