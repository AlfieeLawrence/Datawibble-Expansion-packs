#!/usr/bin/env python3
"""Validate every packs/*/pack.json against the DataWibble 1.4.0 pack parser.

    python scripts/validate.py [--platform-checkout PATH] [--bundle dist/x.dwpack ...]

Without --platform-checkout this applies a copy of the rules from the
platform's public contract (PACK-API.md v1) and its archive loader. With a
DataWibble checkout it ALSO runs the platform's own code, found by file name in
the checkout: language_packs.py (manifest() over a packs.d fragment per pack) and
pack_archive.py (normalize_pack(), the upload/browse gate).
The checkout is only read, never modified.
"""

from __future__ import annotations

import argparse
import ast
import importlib.util
import json
import os
import re
import sys
import tarfile
import tempfile
import types
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACK_ID = re.compile(r"[a-z][a-z0-9-]{0,62}")
ARCHIVE_REQUIRED = ("id", "display_name", "kernel_spec", "image_component", "image_tag",
                    "minimum_platform_version", "notebook_language")
RESERVED = {"sql", "cypher", "opencypher", "python", "python3"}
# IPython built-in cell magics a pack would silently shadow in the notebook.
IPYTHON_BUILTINS = {"bash", "sh", "html", "javascript", "js", "latex", "markdown", "perl", "ruby", "script",
                    "svg", "writefile", "capture", "timeit", "time", "prun", "debug", "file", "pypy", "python2"}


def local_rules(pack: dict, where: str, errors: list[str]) -> None:
    def err(msg: str) -> None:
        errors.append(f"{where}: {msg}")

    for k in ARCHIVE_REQUIRED + ("version",):
        if not (isinstance(pack.get(k), str) and pack[k].strip()):
            err(f"missing required string field {k!r}")
    pid = pack.get("id", "")
    if not PACK_ID.fullmatch(pid or ""):
        err(f"invalid id {pid!r}")
    if pack.get("image_component") != f"kernel-{pid}":
        err("image_component must be kernel-<id> (the broker only loads kernel-<id> tags)")
    tag = pack.get("image_tag", "")
    if tag.rsplit("/", 1)[-1].rpartition(":")[0] != f"kernel-{pid}":
        err("image_tag must be kernel-<id>:<version>")
    if tag.rpartition(":")[2] != pack.get("version"):
        err("image_tag version must equal pack version")
    if pack.get("schema_version", 1) != 1:
        err("schema_version must be 1")
    magics = pack.get("magic_names")
    if not isinstance(magics, list) or not magics or any(not isinstance(m, str) or not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", m) for m in magics):
        err("magic_names must be a non-empty list of identifiers")
    else:
        clash = [m for m in magics if m.lower() in RESERVED]
        if clash:
            err(f"magic names reserved for built-ins: {clash}")
        shadow = [m for m in magics if m in IPYTHON_BUILTINS]
        if shadow:
            print(f"warning {where}: %%{', %%'.join(shadow)} replaces the IPython built-in magic while this pack is active")
    exts = pack.get("extensions")
    if not isinstance(exts, list) or any(not isinstance(e, str) or not e.startswith(".") for e in exts):
        err("extensions must be a list of '.suffix' strings")
    runners = pack.get("runners", {})
    if not isinstance(runners, dict):
        err("runners must be an object (extension -> command)")
    else:
        for ext, cmd in runners.items():
            s = (cmd or "").strip()
            if not s or s.startswith("#") or " or " in s or "->" in s or s.lower().startswith("evaluate"):
                err(f"runner for {ext} is not a runnable command: {cmd!r}")
            if "{file}" not in s and "{dir}" not in s:
                err(f"runner for {ext} does not use {{file}} or {{dir}}")
    size = pack.get("size_bytes", 0)
    if type(size) is not int or size < 0:
        err("size_bytes must be a non-negative integer")
    mpv = pack.get("minimum_platform_version", "")
    if not re.fullmatch(r"\d+\.\d+\.\d+", mpv or ""):
        err("minimum_platform_version must look like 1.4.0")


def load_platform(checkout: Path):
    """Import the platform's stdlib-only parsers straight from the checkout (read-only)."""
    def find(name: str) -> Path:
        hits = sorted(p for p in checkout.rglob(name)
                      if "services" in p.parts and "tests" not in p.parts and "node_modules" not in p.parts)
        if not hits:
            raise SystemExit(f"--platform-checkout: no services/{name} under {checkout}")
        return hits[0]

    lp_path = find("language_packs.py")
    pa_path = find("pack_archive.py")
    spec = importlib.util.spec_from_file_location("dw_language_packs", lp_path)
    lp = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(lp)  # type: ignore[union-attr]
    # pack_archive imports fastapi + platform modules; pull out only its pure validation code.
    pa_src = pa_path.read_text(encoding="utf-8")
    tree = ast.parse(pa_src)
    keep = [n for n in tree.body if (
        isinstance(n, ast.Assign) and any(getattr(t, "id", "") in ("_REQUIRED", "_FRAGMENT_FIELDS") for t in n.targets)
    ) or (isinstance(n, ast.ClassDef) and n.name == "PackArchiveError") or (
        isinstance(n, ast.FunctionDef) and n.name == "normalize_pack")]
    mod = types.ModuleType("dw_pack_archive_rules")
    mod.__dict__.update({"language_packs": lp, "Any": object})
    exec(compile(ast.Module(body=[ast.parse("from __future__ import annotations").body[0], *keep], type_ignores=[]),
                 str(pa_path), "exec"), mod.__dict__)
    return lp, mod


def platform_rules(lp, pa, packs: list[dict], errors: list[str]) -> list[str]:
    notes = []
    normalized = []
    for pack in packs:
        try:
            normalized.append(pa.normalize_pack(dict(pack)))
        except Exception as exc:  # PackArchiveError
            errors.append(f"{pack.get('id')}: platform normalize_pack rejected it: {exc}")
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp) / "manifest.json"
        base.write_text(json.dumps({"schema_version": 1, "packs": []}), encoding="utf-8")
        frags = Path(tmp) / "packs.d"
        frags.mkdir()
        for entry in normalized:
            (frags / f"{entry['id']}.json").write_text(json.dumps({"schema_version": 1, "packs": [entry]}), encoding="utf-8")
        old = os.environ.get("DW_PACK_MANIFEST")
        os.environ["DW_PACK_MANIFEST"] = str(base)
        try:
            lp._manifest_cache.update(value=None, signature=None, mtime=None)
            merged = lp.manifest()
            notes.append(f"platform language_packs.manifest() accepted {len(merged['packs'])} pack fragment(s)")
            for entry in merged["packs"]:
                notes.append(f"  {entry['id']}: image on a node = {lp.pack_image(entry)} (DW_VERSION/DW_REGISTRY of that node)")
        except Exception as exc:
            errors.append(f"platform language_packs.manifest() rejected the fragments: {exc}")
        finally:
            if old is None:
                os.environ.pop("DW_PACK_MANIFEST", None)
            else:
                os.environ["DW_PACK_MANIFEST"] = old
    return notes


def check_bundle(path: Path, errors: list[str]) -> None:
    import io
    import shutil
    import subprocess
    raw = path.read_bytes()
    if raw[:4] != b"(\xb5/\xfd":
        errors.append(f"{path.name}: outer archive is not zstd (install.sh --with-bundle pipes it through zstd -d)")
        return
    data = None
    try:
        import zstandard  # type: ignore
        data = zstandard.ZstdDecompressor().stream_reader(io.BytesIO(raw)).read()
    except ImportError:
        if shutil.which("zstd"):
            data = subprocess.run(["zstd", "-d", "-c", str(path)], check=True, capture_output=True).stdout
    if data is None:
        print(f"note: no zstd on this host; skipped member check for {path.name}")
        return
    with tarfile.open(fileobj=io.BytesIO(data)) as tf:
        names = {m.name.lstrip("./") for m in tf.getmembers()}
        manifest = json.load(tf.extractfile("manifest.json"))
    if manifest.get("schema_version") != 1:
        errors.append(f"{path.name}: manifest.json schema_version must be 1")
    for p in manifest.get("packs", []):
        if f"{p['id']}.tar.zst" not in names:
            errors.append(f"{path.name}: missing {p['id']}.tar.zst")
    for need in ("pack.json", "manifest.json"):
        if need not in names:
            errors.append(f"{path.name}: missing {need}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--platform-checkout", type=Path, default=os.environ.get("DW_PLATFORM_CHECKOUT"))
    ap.add_argument("--bundle", type=Path, nargs="*", default=[])
    a = ap.parse_args()
    errors: list[str] = []
    packs = []
    magic_owner: dict[str, str] = {}
    for f in sorted((ROOT / "packs").glob("*/pack.json")):
        pack = json.loads(f.read_text(encoding="utf-8"))
        local_rules(pack, f.parent.name, errors)
        if pack.get("id") != f.parent.name:
            errors.append(f"{f.parent.name}: id must match its folder name")
        for m in pack.get("magic_names") or []:
            if m in magic_owner:
                errors.append(f"{pack['id']}: magic %%{m} already claimed by {magic_owner[m]}")
            magic_owner[m] = pack["id"]
        for sub in ("Dockerfile", "README.md", "THIRD_PARTY_NOTICES.md", "SOURCES.md"):
            if not (f.parent / sub).is_file():
                errors.append(f"{pack['id']}: missing {sub}")
        if not list((f.parent / "smoke").glob("hello.*")) or not list((f.parent / "smoke").glob("roundtrip.*")):
            errors.append(f"{pack['id']}: missing smoke/hello.* or smoke/roundtrip.*")
        packs.append(pack)
    print(f"checked {len(packs)} pack.json file(s) with the local contract rules")
    if a.platform_checkout:
        lp, pa = load_platform(Path(a.platform_checkout))
        for line in platform_rules(lp, pa, packs, errors):
            print(line)
    for b in a.bundle:
        check_bundle(b, errors)
    if errors:
        print("\n".join(f"ERROR {e}" for e in errors))
        return 1
    print("all pack metadata valid")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
