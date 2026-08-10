#!/usr/bin/env bash
# Entry point sourced from ~/.profile. Adds the manifest directories to PATH
# once per shell; sourcing it again is a no-op because entries are deduplicated.

_path_profile_root() {
  local src=${BASH_SOURCE[0]:-$0}
  (cd -- "$(dirname -- "$src")" >/dev/null 2>&1 && pwd)
}

PROFILE_ROOT=$(_path_profile_root)
export PROFILE_ROOT

# shellcheck source=lib/path.sh
. "$PROFILE_ROOT/lib/path.sh"

path_apply_config "${PATH_CONFIG:-$PROFILE_ROOT/config/paths.json}"

unset -f _path_profile_root
