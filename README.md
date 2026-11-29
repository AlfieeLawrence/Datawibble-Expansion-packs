# DataWibble expansion packs

Slim, working language packs for **DataWibble 1.4.0**: one directory per pack,
each building a standalone sidecar kernel image (`kernel-<id>:1.0.0`) and a
`.dwpack` bundle you can install into a 1.4.0 server.

| Pack | Kernel | Magics |
| --- | --- | --- |
| [c](packs/c) | TinyCC via dwpack-kernel | `%%c` |
| [cpp](packs/cpp) | g++ (C++20) via dwpack-kernel | `%%cpp` |
| [dotnet](packs/dotnet) | .NET Interactive (C#, F#, PowerShell) | `%%csharp`, `%%dotnet` |
| [go](packs/go) | GoNB | `%%go` |
| [java](packs/java) | JJava (JShell) | `%%java` |
| [javascript](packs/javascript) | tslab (Node 24) | `%%javascript`, `%%node` |
| [julia](packs/julia) | IJulia (Julia 1.12) | `%%julia` |
| [octave](packs/octave) | octave_kernel | `%%octave` |
| [php](packs/php) | PHP 8 via dwpack-kernel | `%%php` |
| [r](packs/r) | IRkernel | `%%r` |
| [ruby](packs/ruby) | IRuby | `%%ruby` |
| [rust](packs/rust) | evcxr | `%%rust` |
| [scala](packs/scala) | Almond (Scala 2.13) | `%%scala` |
| [swift](packs/swift) | Swift 6 via dwpack-kernel | `%%swift` |
| [typescript](packs/typescript) | tslab (TypeScript) | `%%typescript`, `%%ts` |
| [webdev](packs/webdev) | bash + Node + PHP + Composer | `%%webdev` |

Measured image and `.dwpack` sizes and the latest smoke results are in
[SIZE.md](SIZE.md).

## How the packs are built

- Every image starts from one shared, pinned base (`common/base.Dockerfile`:
  `python:3.13.18-slim-trixie` + `jupyter_client` + DuckDB + `dw-exchange`), never
  from a DataWibble image. Packs are multi-stage: compilers, SDKs and package
  caches stay in build stages; docs, man pages, caches and `__pycache__` are stripped.
- The image runs as uid 1000 / gid 100 with the workspace at `/home/jovyan/work`,
  no `ENTRYPOINT`, and the kernelspec named in `pack.json` (see
  [PACK-CONTRACT.md](PACK-CONTRACT.md)).
- **Data exchange:** each language has a small shim (`dw.read`, `dw.write`,
  `temp_save`, `temp_load`) over the `dw-exchange` CLI. Tables move between
  languages as Parquet files in `<workspace>/.dw/exchange/`, and to/from DataWibble's
  `~temp` schema with the kernel's scoped `DW_TOKEN`. No shim ever logs in with a
  username or password.
- Versions are pinned in each Dockerfile's `ARG`s, `requirements.txt`, `gems.txt`,
  `r-packages.txt` and the Julia `Manifest.toml`; direct downloads have checksums
  (Swift is GPG-verified).

## Build on Windows (Docker Desktop)

Needs Docker Desktop running (Linux containers) and Git for Windows (Git Bash).
Host Python is optional: helper scripts use Python 3 if found, and `zstd` runs in a
small container if it is not installed.

```bash
# Git Bash, in this folder
bash scripts/build.sh c            # one pack  -> kernel-c:1.0.0
bash scripts/build.sh all          # every pack
bash scripts/smoke.sh c            # kernel_info + hello world + Parquet round trip
bash scripts/bundle.sh c           # -> dist/c-1.0.0.dwpack (+ .sha256)
bash scripts/run-all.sh all        # build + smoke + bundle every pack, logs in .logs/
bash scripts/measure.sh            # rewrite SIZE.md from the built images and bundles
python scripts/validate.py         # pack.json checks (add --platform-checkout <DataWibble checkout>)
```

From PowerShell use `.\packs.ps1 build c`, `.\packs.ps1 smoke all`, and so on
(it calls the same scripts through Git Bash). On Linux/macOS run the same `bash`
commands.

## Install into DataWibble 1.4.0

The licence must include the **`language_packs`** feature (and `language_packs_max`
must allow another pack), otherwise installation is refused. Check with
`dw-license status` on the server or in Settings.

**From the install folder (recommended).** Copy the `.dwpack` to the server and,
in the folder the live install runs from:

```bash
./install.sh --yes --with-bundle /path/to/r-1.0.0.dwpack
```

This verifies the checksums, loads `kernel-<id>`, retags it for the install and
runs the licence-gated pack install. (Use `--with-bundle`; `--with-pack` in 1.4.0
is parsed as a pack id, see the gaps below.)

**From the web UI.** Settings → Language packs → upload the `.dwpack`, or put it in
the server's packs folder and pick it in the server browser, then install/activate
the pack. See the known gaps below if an upload does not activate.

Then use the pack's magic in a notebook cell, e.g.

```
%%r
df <- dw_read("orders")
```

## CI (GitHub Actions)

Which packs CI builds is recorded in [`packs/STATUS.json`](packs/STATUS.json):
`stable` packs are built, smoke-tested and uploaded; `in-progress` packs still
appear in the matrix as an explicit notice job (they are never silently skipped)
and are re-enabled once they pass locally.

- [`.github/workflows/build.yml`](.github/workflows/build.yml) runs on pushes to
  `main` and on pull requests: validates every `pack.json`, runs the leak and secret
  scans, works out which packs changed (`scripts/changed-packs.sh`; changes to
  `common/`, `scripts/`, `tests/` or the workflows rebuild everything), then for each
  changed pack builds it with the buildx GitHub cache, smoke-tests it, bundles it and
  uploads `dwpack-<id>-<arch>` as an artifact. amd64 always; arm64 on GitHub's arm
  runners when the repository is public. Run every pack by hand with
  *Actions → build → Run workflow* (`packs: all`).
- [`.github/workflows/release.yml`](.github/workflows/release.yml) runs on a `v*`
  tag: builds and smoke-tests every pack and attaches each `.dwpack` and `.sha256`
  to the GitHub Release (each asset is checked to be under 2 GiB).

```bash
git tag v1.0.0 && git push origin v1.0.0
```

## Repository layout

```
common/        shared base image, dw-exchange, dwpack-kernel, start-kernel.py
packs/<id>/    pack.json, Dockerfile, client shim, smoke cells, README, notices, sources
scripts/       build, smoke, bundle, measure, validate, leaks, secrets scan
tests/         smoke client, mock ~temp API, round-trip checker
```

## Licence

MIT, see [LICENSE](LICENSE). Each pack's third-party components and their licences
are listed in `packs/<id>/THIRD_PARTY_NOTICES.md` and shipped inside the image under
`/usr/share/doc/dwpack/`.
