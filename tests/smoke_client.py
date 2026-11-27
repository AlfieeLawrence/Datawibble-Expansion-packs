"""Run inside a pack container, like the platform's sidecar relay does.

    python smoke_client.py <connection-file> <cell-file> [--timeout S]

Connects with jupyter_client.BlockingKernelClient, checks the kernel_info
reply, executes one cell and prints a JSON line:
    {"ok": bool, "output": <stream text>, "error": str, "kernel_info": {...},
     "rich": <execute_result/display_data text/plain>}

Only ``stream`` output counts as "output", because that is all the platform
relay (POST /api/language-packs/{id}/execute) forwards today.
"""

import json
import sys
import time

from jupyter_client import BlockingKernelClient


def main() -> int:
    conn, cell = sys.argv[1], sys.argv[2]
    timeout = float(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[3] == "--timeout" else 600.0
    code = open(cell, encoding="utf-8").read()
    c = BlockingKernelClient()
    c.load_connection_file(conn)
    c.start_channels()
    c.wait_for_ready(timeout=120)
    info = c.kernel_info(reply=True, timeout=60)["content"]
    mid = c.execute(code)
    out, err, rich = [], [], []
    end = time.time() + timeout
    done = False
    while time.time() < end and not done:
        try:
            msg = c.get_iopub_msg(timeout=1)
        except Exception:
            continue
        if msg.get("parent_header", {}).get("msg_id") != mid:
            continue
        t, ct = msg.get("msg_type"), msg.get("content") or {}
        if t == "stream":
            out.append(ct.get("text") or "")
        elif t == "error":
            err.append("\n".join(ct.get("traceback") or [ct.get("evalue") or "error"]))
        elif t in ("execute_result", "display_data"):
            rich.append((ct.get("data") or {}).get("text/plain", ""))
        elif t == "status" and ct.get("execution_state") == "idle":
            done = True
    reply = {}
    try:
        reply = c.get_shell_msg(timeout=10)["content"]
    except Exception:
        pass
    c.stop_channels()
    status = reply.get("status")
    print(json.dumps({
        "ok": done and not err and status in (None, "ok"),
        "timed_out": not done,
        "output": "".join(out),
        "error": "".join(err) or (reply.get("evalue") or "" if status == "error" else ""),
        "rich": "\n".join(rich),
        "kernel_info": {
            "status": info.get("status"),
            "protocol_version": info.get("protocol_version"),
            "implementation": info.get("implementation"),
            "language": (info.get("language_info") or {}).get("name"),
            "language_version": (info.get("language_info") or {}).get("version"),
        },
    }))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
