"""Verify the smoke round trip inside the pack image.

The pack's roundtrip cell must read exchange table `smoke_in`
(id, name, value = 1/alpha/1.5, 2/beta/2.5, 3/gamma/4.0), write `smoke_out`
with columns id, name, doubled (= value * 2), and push it to ~temp with the
shim. This checks the Parquet file and the mock API log.
"""

import json
import sys

import duckdb

out_path, api_log = sys.argv[1], sys.argv[2]
con = duckdb.connect()
rows = con.execute(
    f"SELECT CAST(id AS BIGINT), CAST(name AS VARCHAR), CAST(doubled AS DOUBLE) FROM read_parquet('{out_path}') ORDER BY 1"
).fetchall()
expected = [(1, "alpha", 3.0), (2, "beta", 5.0), (3, "gamma", 8.0)]
problems = []
if rows != expected:
    problems.append(f"smoke_out rows {rows!r} != {expected!r}")
log = json.load(open(api_log, encoding="utf-8"))
violations = [e for e in log["events"] if "violation" in e]
saves = [e for e in log["events"] if e.get("call") == "POST /api/temp/tables" and e.get("name") == "smoke_out"]
if violations:
    problems.append(f"API contract violations: {violations}")
if not saves or saves[-1].get("rows") != 3:
    problems.append("shim did not push smoke_out (3 rows) to ~temp with the bearer token")
print(json.dumps({"ok": not problems, "rows": rows, "problems": problems}))
sys.exit(1 if problems else 0)
