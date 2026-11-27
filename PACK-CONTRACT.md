# What a DataWibble 1.4.0 language pack has to provide

This is the contract these packs are built and smoke-tested against, written from
the outside (what the sidecar host does with a pack image), not a copy of
DataWibble documentation.

## pack.json (schema_version 1)

Required: `id` (`^[a-z][a-z0-9-]{0,31}$`), `display_name`, `kernel_spec`,
`image_component` (`kernel-<id>`), `image_tag`, `minimum_platform_version`,
`notebook_language`. Optional and used here: `version`, `magic_names` (cell magics;
`sql`, `cypher`, `opencypher`, `python`, `python3` are reserved), `extensions` and
`runners` (`{file}` placeholder) for running script files, `client`, `syntax`,
`size_bytes`, `notes`. `scripts/validate.py` checks all of this, and with
`--platform-checkout <path>` also runs the platform's own parser over each file.

## The image

The sidecar is started from `kernel-<id>:<platform version>` with:

- no `User`: the image's `USER` is used, and it must be uid 1000 / gid 100 so the
  shared workspace volume stays writable
- the workspace volume mounted at `/home/jovyan/work` (also the working directory)
- `Cmd` = `python /home/jovyan/work/.dw/kernels/start-kernel.py --kernel <kernel_spec>
  --connection /home/jovyan/work/.dw/kernels/<id>/kernel.json`, with no entrypoint
  override, so the image must not set an `ENTRYPOINT`, and `python` with
  `jupyter_client` must be on `PATH`
- `jupyter kernelspec list` (run with `/bin/sh -c`) must list `kernel_spec`
- 2 GiB memory, 512 pids, all capabilities dropped, `no-new-privileges`
- environment: `API_URL` (bare origin, e.g. `http://api:8000`), `DW_TOKEN` (a kernel
  token scoped to `/api/temp/` and `/api/storage/`), `DW_PASSWORD` (the same token,
  for older shims) and `DW_KERNEL_ADVERTISE_IP`
- cell output is relayed from `stream` messages (stdout/stderr) only

## .dwpack bundle

A zstd-compressed tar containing `pack.json`, `manifest.json`
(`{"schema_version": 1, "packs": [...]}`), the image as `<id>.tar.zst`
(`docker save` output) and `<id>.tar.zst.sha256`.
