"""Tiny stand-in for the platform's ~temp routes, used only by the smoke tests.

    python mock_api.py <port> <expected-token> <log-file>

Accepts only bearer-token calls to /api/temp/*. Anything else (for example a
login with a username and password) is recorded as a violation and refused,
so a smoke test fails if a shim ever tries it.
"""

import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT, TOKEN, LOG = int(sys.argv[1]), sys.argv[2], sys.argv[3]
TABLES: dict = {}
EVENTS: list = []


def record(event: dict) -> None:
    EVENTS.append(event)
    with open(LOG, "w", encoding="utf-8") as fh:
        json.dump({"events": EVENTS, "tables": sorted(TABLES)}, fh)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):  # quiet
        pass

    def _reply(self, code: int, body) -> None:
        data = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _auth(self) -> bool:
        ok = self.headers.get("Authorization") == f"Bearer {TOKEN}"
        if not self.path.startswith("/api/temp"):
            record({"violation": f"{self.command} {self.path}"})
            self._reply(404, {"detail": "not part of the pack contract"})
            return False
        if not ok:
            record({"violation": f"bad auth on {self.command} {self.path}"})
            self._reply(401, {"detail": "bad token"})
            return False
        return True

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        return json.loads(self.rfile.read(n) or b"{}")

    def do_GET(self):
        if not self._auth():
            return
        record({"call": "GET " + self.path})
        self._reply(200, {"tables": [{"name": k, "rows": len(v["rows"])} for k, v in TABLES.items()]})

    def do_DELETE(self):
        if not self._auth():
            return
        TABLES.pop(self.path.rsplit("/", 1)[-1], None)
        record({"call": "DELETE " + self.path})
        self._reply(200, {"ok": True})

    def do_POST(self):
        if not self._auth():
            return
        body = self._body()
        if self.path == "/api/temp/tables":
            TABLES[body["name"]] = {"columns": body["columns"], "rows": body["rows"], "types": body.get("types")}
            record({"call": "POST /api/temp/tables", "name": body["name"], "rows": len(body["rows"]),
                    "columns": body["columns"], "types": body.get("types")})
            self._reply(200, {"ok": True, "name": body["name"], "rows": len(body["rows"])})
        elif self.path == "/api/temp/query":
            sql = body.get("sql", "")
            name = sql.rsplit("~temp.", 1)[-1].strip().strip(";")
            t = TABLES.get(name)
            record({"call": "POST /api/temp/query", "sql": sql})
            if not t:
                self._reply(404, {"detail": f"no ~temp.{name}"})
                return
            self._reply(200, {"is_result_set": True, "columns": [{"name": c} for c in t["columns"]], "rows": t["rows"]})
        else:
            record({"violation": "POST " + self.path})
            self._reply(404, {"detail": "unknown"})


if __name__ == "__main__":
    record({"started": True})
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
