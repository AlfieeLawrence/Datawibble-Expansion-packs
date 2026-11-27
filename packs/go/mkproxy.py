"""Lay out the dw shim as a Go module proxy (file:// GOPROXY) so `import "dwpack.dev/dw"`
resolves offline in every GoNB cell and `go run` file, with no go.work edits."""
import json
import sys
import zipfile
from pathlib import Path

src, dest, version = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
mod = "dwpack.dev/dw"
at = dest / mod / "@v"
at.mkdir(parents=True, exist_ok=True)
(at / "list").write_text(version + "\n")
(at / f"{version}.info").write_text(json.dumps({"Version": version, "Time": "2026-11-26T00:00:00Z"}))
(at / f"{version}.mod").write_text((src / "go.mod").read_text())
with zipfile.ZipFile(at / f"{version}.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted(src.iterdir()):
        if f.is_file():
            z.write(f, f"{mod}@{version}/{f.name}")
print(at)
