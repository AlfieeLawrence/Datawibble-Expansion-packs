"""dw-exchange: move tables between notebook languages as Parquet files.

Every language shim in this repository calls this one tool, so all packs
read and write the same files the built-in Python kernel sees:

    <workspace>/.dw/exchange/<name>.parquet

The workspace is the shared notebook volume mounted at /home/jovyan/work
(override with DW_WORKSPACE, or point straight at a folder with
DW_EXCHANGE_DIR). In Python: ``pandas.read_parquet(".dw/exchange/x.parquet")``.

It can also push a table into, or pull one out of, the platform's private
``~temp`` session store (``dw.temp``) using only the scoped kernel token the
sidecar is given (DW_TOKEN, or DW_PASSWORD when it carries that same token).
It never logs in with a username or password.

Usage:
    dw-exchange write NAME [--format csv|json] [--input FILE] [--print-path]   (stdin by default)
    dw-exchange read NAME  [--format csv|json] [--output FILE]  (stdout by default)
    dw-exchange path NAME
    dw-exchange list
    dw-exchange delete NAME
    dw-exchange temp-save NAME [--table TABLE]
    dw-exchange temp-load TABLE [--name NAME] [--max-rows N]
    dw-exchange temp-query SQL --name NAME [--max-rows N]
    dw-exchange temp-list
    dw-exchange temp-drop TABLE
"""

from __future__ import annotations

import argparse
import datetime as _dt
import decimal
import json
import os
import re
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any, Iterable

_NAME = re.compile(r"^[A-Za-z_][A-Za-z0-9_.-]{0,127}$")
_TABLE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]{0,62}$")
DEFAULT_WORKSPACE = "/home/jovyan/work"


class ExchangeError(RuntimeError):
    pass


# --- locations -------------------------------------------------------------------------------


def workspace() -> Path:
    env = (os.getenv("DW_WORKSPACE") or "").strip()
    if env:
        return Path(env)
    if Path(DEFAULT_WORKSPACE).is_dir():
        return Path(DEFAULT_WORKSPACE)
    return Path.cwd()


def exchange_dir() -> Path:
    env = (os.getenv("DW_EXCHANGE_DIR") or "").strip()
    return Path(env) if env else workspace() / ".dw" / "exchange"


def _check_name(name: str) -> str:
    if not _NAME.match(name or ""):
        raise ExchangeError(f"invalid exchange name {name!r} (letters, digits, _ . -; start with a letter or _)")
    return name


def path_for(name: str) -> Path:
    return exchange_dir() / f"{_check_name(name)}.parquet"


def _sql_str(value: str) -> str:
    return "'" + str(value).replace("'", "''") + "'"


def _duckdb():
    try:
        import duckdb  # type: ignore
    except ImportError as exc:  # pragma: no cover - always installed in pack images
        raise ExchangeError("duckdb is not installed in this image") from exc
    con = duckdb.connect(":memory:")
    # Packs run offline: never auto-install or auto-load extensions from the network.
    con.execute("SET autoinstall_known_extensions=false")
    con.execute("SET autoload_known_extensions=false")
    return con


# --- Parquet <-> CSV / JSON ---------------------------------------------------------------------


def write_table(name: str, data: bytes | str, fmt: str = "csv") -> Path:
    """Write CSV (with header) or JSON (array of objects or NDJSON) as <name>.parquet."""
    dest = path_for(name)
    dest.parent.mkdir(parents=True, exist_ok=True)
    raw = data.encode("utf-8") if isinstance(data, str) else data
    if not raw.strip():
        raise ExchangeError("no input rows (expected CSV with a header row, or JSON)")
    suffix = ".csv" if fmt == "csv" else ".json"
    with tempfile.TemporaryDirectory(prefix="dwx-") as tmp:
        src = Path(tmp) / f"in{suffix}"
        src.write_bytes(raw)
        out = Path(tmp) / "out.parquet"
        con = _duckdb()
        try:
            if fmt == "csv":
                reader = f"read_csv({_sql_str(str(src))}, header=true, auto_detect=true)"
            elif fmt == "json":
                reader = f"read_json({_sql_str(str(src))}, auto_detect=true)"
            else:
                raise ExchangeError(f"unknown format {fmt!r}")
            con.execute(f"COPY (SELECT * FROM {reader}) TO {_sql_str(str(out))} (FORMAT parquet)")
        finally:
            con.close()
        tmp_dest = dest.with_name(f".{dest.name}.{os.getpid()}.tmp")
        tmp_dest.write_bytes(out.read_bytes())
        os.replace(tmp_dest, dest)
    return dest


def read_table(name: str, fmt: str = "csv") -> bytes:
    src = path_for(name)
    if not src.is_file():
        raise ExchangeError(f"no exchange table named {name!r} ({src})")
    with tempfile.TemporaryDirectory(prefix="dwx-") as tmp:
        out = Path(tmp) / ("out.csv" if fmt == "csv" else "out.json")
        con = _duckdb()
        try:
            query = f"SELECT * FROM read_parquet({_sql_str(str(src))})"
            if fmt == "csv":
                con.execute(f"COPY ({query}) TO {_sql_str(str(out))} (FORMAT csv, HEADER true)")
            elif fmt == "json":
                con.execute(f"COPY ({query}) TO {_sql_str(str(out))} (FORMAT json, ARRAY true)")
            else:
                raise ExchangeError(f"unknown format {fmt!r}")
        finally:
            con.close()
        body = out.read_bytes()
    if fmt == "json" and not body.strip():
        body = b"[]"
    return body


def rows_of(name: str) -> tuple[list[str], list[list[Any]], dict[str, str]]:
    """(columns, rows, duckdb type names) of an exchange table."""
    src = path_for(name)
    if not src.is_file():
        raise ExchangeError(f"no exchange table named {name!r} ({src})")
    con = _duckdb()
    try:
        rel = con.execute(f"SELECT * FROM read_parquet({_sql_str(str(src))})")
        columns = [d[0] for d in rel.description]
        types = {d[0]: str(d[1]) for d in rel.description}
        rows = [list(r) for r in rel.fetchall()]
    finally:
        con.close()
    return columns, rows, types


def list_tables() -> list[str]:
    d = exchange_dir()
    if not d.is_dir():
        return []
    return sorted(p.stem for p in d.glob("*.parquet"))


def delete_table(name: str) -> bool:
    p = path_for(name)
    if p.is_file():
        p.unlink()
        return True
    return False


# --- ~temp session tables over the public, token-only API ---------------------------------------


def token() -> str:
    tok = (os.getenv("DW_TOKEN") or "").strip()
    if tok:
        return tok
    alias = (os.getenv("DW_PASSWORD") or "").strip()
    # DW_PASSWORD is only an alias for the same scoped token. Never treat it as a login password.
    if alias.count(".") == 2:
        return alias
    return ""


def api_base() -> str:
    base = (os.getenv("API_URL") or "").strip().rstrip("/")
    if not base:
        raise ExchangeError("API_URL is not set (the platform sets it inside a pack sidecar)")
    # PACK-API documents API_URL as ".../api"; sidecars currently get the bare origin. Accept both.
    if base.endswith("/api"):
        base = base[: -len("/api")]
    return base


def _request(method: str, path: str, body: Any = None, timeout: float = 120.0) -> Any:
    tok = token()
    if not tok:
        raise ExchangeError("DW_TOKEN is not set (or DW_PASSWORD does not hold a token)")
    if not path.startswith("/api/temp/") and path != "/api/temp":
        raise ExchangeError("packs may only call the documented ~temp data routes")
    data = None if body is None else json.dumps(body, default=_json_default).encode("utf-8")
    req = urllib.request.Request(api_base() + path, data=data, method=method)
    req.add_header("Authorization", f"Bearer {tok}")
    req.add_header("Accept", "application/json")
    if data is not None:
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            text = resp.read().decode("utf-8")
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", "replace")[:400]
        raise ExchangeError(f"{method} {path} failed: HTTP {exc.code} {detail}") from None
    except urllib.error.URLError as exc:
        raise ExchangeError(f"{method} {path} failed: {exc.reason}") from None
    return json.loads(text) if text.strip() else {}


def _json_default(value: Any) -> Any:
    if isinstance(value, (_dt.datetime, _dt.date, _dt.time)):
        return value.isoformat()
    if isinstance(value, decimal.Decimal):
        return float(value)
    if isinstance(value, (bytes, bytearray)):
        return value.hex()
    if isinstance(value, _dt.timedelta):
        return value.total_seconds()
    return str(value)


def _temp_type(duck: str) -> str | None:
    t = duck.upper()
    if t == "BOOLEAN":
        return "BOOLEAN"
    if t in {"TINYINT", "SMALLINT", "INTEGER", "BIGINT", "UTINYINT", "USMALLINT", "UINTEGER", "UBIGINT", "HUGEINT"}:
        return "BIGINT"
    if t in {"FLOAT", "DOUBLE", "REAL"} or t.startswith("DECIMAL"):
        return "DOUBLE"
    if t.startswith("TIMESTAMP"):
        return "TIMESTAMP"
    if t == "DATE":
        return "DATE"
    return None


def temp_save(name: str, table: str | None = None, replace: bool = True) -> Any:
    table = table or name
    if not _TABLE.match(table):
        raise ExchangeError(f"invalid ~temp table name {table!r}")
    columns, rows, types = rows_of(name)
    temp_types = {c: t for c in columns if (t := _temp_type(types[c]))}
    return _request("POST", "/api/temp/tables", {
        "name": table, "columns": columns, "rows": rows, "types": temp_types, "replace": replace,
    })


def _result_rows(result: dict[str, Any]) -> tuple[list[str], list[list[Any]]]:
    cols = result.get("columns") or []
    names = [c.get("name") if isinstance(c, dict) else str(c) for c in cols]
    rows = []
    for row in result.get("rows") or []:
        if isinstance(row, dict):
            rows.append([row.get(n) for n in names])
        else:
            rows.append(list(row))
    return names, rows


def _write_rows(name: str, columns: list[str], rows: Iterable[list[Any]]) -> Path:
    records = [dict(zip(columns, r)) for r in rows]
    if not records:
        raise ExchangeError("query returned no rows; nothing to write")
    return write_table(name, json.dumps(records, default=_json_default), "json")


def temp_query(sql: str, name: str, max_rows: int = 100_000) -> Path:
    result = _request("POST", "/api/temp/query", {"sql": sql, "max_rows": int(max_rows)})
    columns, rows = _result_rows(result if isinstance(result, dict) else {})
    return _write_rows(name, columns, rows)


def temp_load(table: str, name: str | None = None, max_rows: int = 100_000) -> Path:
    table = table.removeprefix("~temp.")
    if not _TABLE.match(table):
        raise ExchangeError(f"invalid ~temp table name {table!r}")
    return temp_query(f"SELECT * FROM ~temp.{table}", name or table, max_rows)


def temp_list() -> Any:
    return _request("GET", "/api/temp/tables")


def temp_drop(table: str) -> Any:
    table = table.removeprefix("~temp.")
    if not _TABLE.match(table):
        raise ExchangeError(f"invalid ~temp table name {table!r}")
    return _request("DELETE", f"/api/temp/tables/{table}")


# --- CLI -------------------------------------------------------------------------------------------


def _out(data: bytes, output: str | None) -> None:
    if output:
        Path(output).write_bytes(data)
    else:
        sys.stdout.buffer.write(data)
        sys.stdout.buffer.flush()


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(prog="dw-exchange", description=__doc__.split("\n\n")[0])
    sub = p.add_subparsers(dest="cmd", required=True)
    w = sub.add_parser("write"); w.add_argument("name"); w.add_argument("--format", default="csv", choices=["csv", "json"]); w.add_argument("--input"); w.add_argument("--print-path", action="store_true")
    r = sub.add_parser("read"); r.add_argument("name"); r.add_argument("--format", default="csv", choices=["csv", "json"]); r.add_argument("--output")
    pa = sub.add_parser("path"); pa.add_argument("name")
    sub.add_parser("list")
    de = sub.add_parser("delete"); de.add_argument("name")
    ts = sub.add_parser("temp-save"); ts.add_argument("name"); ts.add_argument("--table")
    tl = sub.add_parser("temp-load"); tl.add_argument("table"); tl.add_argument("--name"); tl.add_argument("--max-rows", type=int, default=100_000)
    tq = sub.add_parser("temp-query"); tq.add_argument("sql"); tq.add_argument("--name", required=True); tq.add_argument("--max-rows", type=int, default=100_000)
    sub.add_parser("temp-list")
    td = sub.add_parser("temp-drop"); td.add_argument("table")
    a = p.parse_args(argv)
    try:
        if a.cmd == "write":
            data = Path(a.input).read_bytes() if a.input else sys.stdin.buffer.read()
            dest = write_table(a.name, data, a.format)
            if a.print_path:
                print(dest)
        elif a.cmd == "read":
            _out(read_table(a.name, a.format), a.output)
        elif a.cmd == "path":
            print(path_for(a.name))
        elif a.cmd == "list":
            print("\n".join(list_tables()))
        elif a.cmd == "delete":
            delete_table(a.name)
        elif a.cmd == "temp-save":
            print(json.dumps(temp_save(a.name, a.table), default=_json_default))
        elif a.cmd == "temp-load":
            print(temp_load(a.table, a.name, a.max_rows))
        elif a.cmd == "temp-query":
            print(temp_query(a.sql, a.name, a.max_rows))
        elif a.cmd == "temp-list":
            print(json.dumps(temp_list(), default=_json_default))
        elif a.cmd == "temp-drop":
            print(json.dumps(temp_drop(a.table), default=_json_default))
    except ExchangeError as exc:
        print(f"dw-exchange: {exc}", file=sys.stderr)
        return 1
    except Exception as exc:  # duckdb parse errors etc.
        print(f"dw-exchange: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
