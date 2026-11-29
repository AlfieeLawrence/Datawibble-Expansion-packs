#!/usr/bin/env python3
"""Split a requested pack-id list into CI-stable packs and explicit in-progress ones.

    python scripts/ci-packs.py '["c", "scala", "swift"]'

Prints GitHub Actions output lines:
    packs=<json array of stable ids to build, smoke and bundle>
    deferred=<json array of {"id", "reason"} for requested in-progress packs>

Requested packs marked in-progress are never silently dropped: they appear in
`deferred` so the workflow can run a visible notice job. Unknown ids are an error.
A requested list of [] or the argument `all` (or omitted) means every pack.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STATUS = json.loads((ROOT / "packs" / "STATUS.json").read_text(encoding="utf-8"))
KNOWN = {p.name for p in (ROOT / "packs").iterdir() if (p / "pack.json").is_file()}


def main() -> int:
    raw = sys.argv[1] if len(sys.argv) > 1 else "all"
    if raw in ("", "all", "[]"):
        requested = sorted(KNOWN)
    else:
        requested = json.loads(raw)
        if not isinstance(requested, list):
            print("ci-packs.py: argument must be a JSON array, 'all', or empty", file=sys.stderr)
            return 2

    missing_status = sorted(KNOWN - set(STATUS))
    extra_status = sorted(set(STATUS) - KNOWN)
    if missing_status or extra_status:
        print(f"packs/STATUS.json is out of date (missing {missing_status}, extra {extra_status})", file=sys.stderr)
        return 1

    packs, deferred = [], []
    unknown = []
    for pid in requested:
        st = STATUS.get(pid)
        if not st:
            unknown.append(pid)
            continue
        kind = st.get("ci")
        if kind == "stable":
            packs.append(pid)
        elif kind == "in-progress":
            deferred.append({"id": pid, "reason": st.get("reason") or "in progress"})
        else:
            print(f"{pid}: unknown ci status {kind!r} (want stable or in-progress)", file=sys.stderr)
            return 1
    if unknown:
        print(f"unknown pack id(s): {unknown}", file=sys.stderr)
        return 1

    def emit(name: str, value: object) -> None:
        text = json.dumps(value, separators=(",", ":"))
        print(f"{name}={text}")

    emit("packs", packs)
    emit("deferred", deferred)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
