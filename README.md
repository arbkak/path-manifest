# path-manifest

Build `PATH` from a small JSON manifest at login time. Entries that do not
exist on disk are skipped, duplicates are dropped, and re-sourcing the
profile leaves the variable unchanged.

## Quick start

```sh
git clone https://github.com/arbkak/path-manifest.git
cd path-manifest
mkdir -p "$HOME/bin" "$HOME/.local/bin"
. ./profile.sh
printf '%s\n' "$PATH" | tr ':' '\n'
```

```text
/home/dev/bin
/home/dev/.local/bin
/usr/local/bin
/usr/bin
/bin
```

Point `~/.profile` at the checkout so every login shell runs it:

```sh
. "$HOME/src/path-manifest/profile.sh"
```

## How it works

`profile.sh` resolves its own directory, sources `lib/path.sh`, then applies
`config/paths.json` (override with `PATH_CONFIG`). Directories that do not
exist are skipped, `prepend` entries land at the front, `append` entries at
the back, and duplicates keep their first position.

## Manifest format

Each entry is one JSON object per line:

```json
{ "path": "~/bin", "mode": "prepend", "require_dir": true }
```

| key | values | default | meaning |
| --- | --- | --- | --- |
| `path` | string | required | directory, `~` expands to `$HOME` |
| `mode` | `prepend`, `append` | `prepend` | where the directory goes |
| `require_dir` | `true`, `false` | `true` | skip when missing |

## Inspecting a manifest

```sh
./scripts/path_report.sh config/paths.json
```

```text
manifest: config/paths.json
entry                  mode     state    expanded
~/bin                  prepend  present  /home/dev/bin
/opt/rpc-endpoints/bin append   missing  /opt/rpc-endpoints/bin
1 required directory missing
```

The report exits non-zero when a required directory is absent, so it works as
a login smoke check.

## Layout

```text
profile.sh              sourced entry point
lib/path.sh             expansion, dedupe, manifest parser
config/paths.json       default manifest
scripts/path_report.sh  status table
tests/run_tests.sh      helper checks
```

## Development

```sh
bash -n profile.sh lib/path.sh scripts/path_report.sh tests/run_tests.sh
./tests/run_tests.sh
```

## Limitations

Manifest parsing expects one entry per line and ignores nested JSON. Only a
leading `~` is expanded; other variables stay literal.
