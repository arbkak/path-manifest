#!/usr/bin/env bash
# Print every manifest entry with its mode, existence state, and expanded path.
set -eu

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/path.sh
. "$ROOT/lib/path.sh"

config=${1:-$ROOT/config/paths.json}
printf 'manifest: %s\n' "$config"
printf '%-22s %-8s %-8s %s\n' entry mode state expanded

missing=0
while IFS=$'\t' read -r entry mode require; do
  expanded=$(path_expand "$entry")
  if [ -d "$expanded" ]; then
    state=present
  else
    state=missing
    if [ "$require" = true ]; then
      missing=$((missing + 1))
    fi
  fi
  printf '%-22s %-8s %-8s %s\n' "$entry" "$mode" "$state" "$expanded"
done < <(path_entries_from_config "$config")

if [ "$missing" -gt 0 ]; then
  if [ "$missing" -eq 1 ]; then
    printf '1 required directory missing\n'
  else
    printf '%d required directories missing\n' "$missing"
  fi
  exit 1
fi
printf 'all required directories present\n'
