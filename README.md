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

Download a `.dwpack` from the [Releases](https://github.com/AlfieeLawrence/Datawibble-Expansion-packs/releases)
page (`<id>-1.0.0-linux-amd64.dwpack` for x86-64 servers, `-linux-arm64` for ARM) and
`SHA256SUMS.txt`, which lists the checksum of every `.dwpack` in the release.

**From the install folder (the supported route in 1.4.0).** Copy the `.dwpack` to the
server and, in the folder the live install runs from:

```bash
sha256sum -c --ignore-missing SHA256SUMS.txt   # in the folder with the download
./install.sh --yes --with-bundle /path/to/go-1.0.0-linux-amd64.dwpack
```

This verifies the checksums, loads `kernel-<id>`, retags it for the install and
runs the licence-gated pack install. Needs `zstd` on the server.

> **Use `--with-bundle`, not `--with-pack`.** The 1.4.0 `install.sh` help text lists
> `--with-pack <file.dwpack>`, but the option parser has no case for it: it is caught by
> the generic `--with-<id>` rule, so it tries to install a pack called `pack` and treats
> the file path as the licence path. `--with-bundle <file>` and `--with-bundle=<file>`
> work.

**From the web UI.** Settings → Language packs → upload, or the server browser. In 1.4.0
this route does not work on a standard install (the API sees the install folder
read-only and hands the broker a temp path it cannot read; see below), so use
`install.sh --with-bundle`.

Then use the pack's magic in a notebook cell, e.g.

```
%%go
fmt.Println("hello from Go")
```

## Known DataWibble 1.4.0 gaps

Found while building these packs against DataWibble 1.4.0 (commit `47fb76e`). They are
platform issues; the packs do not work around them unless noted.

- `install.sh --with-pack` is parsed as pack id `pack` (see above).
- Web UI upload and server-browser install fail: uploads and `packs/packs.d` fragments
  are written under the install folder, which the API mounts read-only; image archives
  are extracted in the API's own temp directory, which the docker broker refuses to read.
- Loading a newer `.dwpack` for a pack that is already installed keeps the old image:
  the retag is skipped when the target tag already exists.
- The platform kernel starter rewrites the connection file's `ip` right after starting
  the kernel. Slow-starting kernels (JVM, Julia, .NET) then try to bind to the
  advertised hostname and die. The dotnet pack starts its kernel through
  `common/dw-kernel-bind`, which binds `0.0.0.0` on the same ports.
- The relay (jupyter_client 8.x without a KernelManager) treats the first heartbeat
  ping not answered within 1 s as kernel death, so a kernel that needs a few seconds
  to open its sockets fails its first cell ("Kernel died before replying to
  kernel_info"). The scala and julia packs start through `common/dw-kernel-hb`, which
  also binds `0.0.0.0` and answers the heartbeat while the kernel process is running;
  readiness is still the kernel's own `kernel_info` reply.
- Pack cells only show `stream` output and errors; `execute_result` / `display_data`
  (last-expression values, rich tables, plots) are dropped, and the relay waits at most
  30 s for a cold kernel. Print results explicitly.
- The kernel token only reaches `/api/temp/` and `/api/storage/`, so the shims exchange
  data through Parquet and `~temp`, not SQL connections.
- No port is published for sidecar dev servers (webdev can build, not serve).
- A pack magic that matches an IPython built-in (`%%javascript`, `%%ruby`, …) replaces it
  without a warning.

## CI (GitHub Actions)

Which packs CI builds is recorded in [`packs/STATUS.json`](packs/STATUS.json):
`stable` packs are built, smoke-tested and uploaded; `in-progress` packs still
appear in the matrix as an explicit notice job (they are never silently skipped)
and are switched to `stable` once they build and smoke-test in CI.

- [`.github/workflows/build.yml`](.github/workflows/build.yml) runs on pushes to
  `main` and on pull requests: validates every `pack.json`, runs the leak and secret
  scans, works out which packs changed (`scripts/changed-packs.sh`; changes to
  `common/`, `scripts/`, `tests/` or the workflows rebuild everything), then for each
  changed pack builds it with the buildx GitHub cache, smoke-tests it, bundles it and
  uploads `dwpack-<id>-<arch>` as an artifact. amd64 always; arm64 on GitHub's arm
  runners when the repository is public. Run every pack by hand with
  *Actions → build → Run workflow* (`packs: all`).
- [`.github/workflows/release.yml`](.github/workflows/release.yml) runs on a `v*`
  tag: builds and smoke-tests every stable pack and attaches each `.dwpack` plus one
  combined `SHA256SUMS.txt` to the GitHub Release (each asset is checked to be under
  2 GiB; the build artifacts keep a per-pack `.sha256`). To publish
  an existing tag again, or for one architecture only, use *Actions → release → Run
  workflow* with `tag` and `arches` (`amd64 arm64`, `amd64` or `arm64`).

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
