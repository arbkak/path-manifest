#!/usr/bin/env bash
# Unit checks for the PATH helpers. Runs against temporary directories so the
# developer's real PATH is never touched.
set -eu

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/path.sh
. "$ROOT/lib/path.sh"

checks=0
fails=0

check_eq() {
  local label=$1 expected=$2 actual=$3
  checks=$((checks + 1))
  if [ "$expected" = "$actual" ]; then
    printf 'ok %s\n' "$label"
  else
    printf 'not ok %s\n  expected: %s\n  actual:   %s\n' "$label" "$expected" "$actual"
    fails=$((fails + 1))
  fi
}

check_ok() {
  local label=$1
  shift
  checks=$((checks + 1))
  if "$@"; then
    printf 'ok %s\n' "$label"
  else
    printf 'not ok %s\n' "$label"
    fails=$((fails + 1))
  fi
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/local/bin"

check_eq "dedupe keeps first order" "/a:/b:/c" "$(path_dedupe "/a:/b:/a:/c:/b")"
check_eq "dedupe drops empty fields" "/a:/b" "$(path_dedupe "/a::/b:")"
check_eq "prepend puts dir first" "$tmp/bin:/usr/bin" "$(path_prepend "$tmp/bin" "/usr/bin")"
check_eq "prepend is idempotent" "$tmp/bin:/usr/bin" "$(path_prepend "$tmp/bin" "$(path_prepend "$tmp/bin" "/usr/bin")")"
check_eq "append puts dir last" "/usr/bin:$tmp/bin" "$(path_append "$tmp/bin" "/usr/bin")"
check_eq "append is idempotent" "/usr/bin:$tmp/bin" "$(path_append "$tmp/bin" "$(path_append "$tmp/bin" "/usr/bin")")"
check_eq "expand home" "$HOME/tools" "$(path_expand "~/tools")"
check_eq "trim strips quotes and spaces" "/plain" "$(path_trim '  "/plain"  ')"

manifest=$tmp/paths.json
cat >"$manifest" <<JSON
{
  "version": 1,
  "entries": [
    { "path": "$tmp/bin", "mode": "prepend", "require_dir": true },
    { "path": "$tmp/local/bin", "mode": "append", "require_dir": true },
    { "path": "$tmp/gone", "mode": "prepend", "require_dir": true }
  ]
}
JSON

entries=$(path_entries_from_config "$manifest")
check_eq "manifest row count" "3" "$(printf '%s\n' "$entries" | wc -l | tr -d ' ')"
check_eq "manifest keeps mode" "append" "$(printf '%s\n' "$entries" | sed -n '2p' | cut -f2)"
check_eq "manifest defaults require_dir" "true" "$(printf '%s\n' "$entries" | sed -n '3p' | cut -f3)"

PATH="/usr/bin:/bin"
path_apply_config "$manifest"
first=$PATH
case ":$PATH:" in
  *":$tmp/bin:"*) check_eq "apply adds existing dir" "yes" "yes" ;;
  *) check_eq "apply adds existing dir" "yes" "no" ;;
esac
case ":$PATH:" in
  *":$tmp/gone:"*) check_eq "apply skips missing dir" "no" "yes" ;;
  *) check_eq "apply skips missing dir" "no" "no" ;;
esac
case "$PATH" in
  *"$tmp/bin"*"$tmp/local/bin"*) check_eq "prepend stays before append" "yes" "yes" ;;
  *) check_eq "prepend stays before append" "yes" "no" ;;
esac

path_apply_config "$manifest"
check_eq "second apply is stable" "$first" "$PATH"

if command -v python3 >/dev/null 2>&1; then
  check_ok "manifest is valid json" python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$ROOT/config/paths.json"
fi

printf '\n%d checks, %d failures\n' "$checks" "$fails"
[ "$fails" -eq 0 ]
