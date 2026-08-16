# shellcheck shell=bash
# PATH helpers sourced by profile.sh and scripts/path_report.sh.
# Every function is pure: it reads arguments and prints. The single exception
# is path_apply_config, which exports the assembled value once.

path_config_default() {
  printf '%s\n' "${PATH_CONFIG:-$HOME/.config/path.d/paths.json}"
}

path_trim() {
  local value=$1
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  value=${value#\"}
  value=${value%\"}
  printf '%s\n' "$value"
}

path_expand() {
  local value
  value=$(path_trim "$1")
  case $value in
    '~') printf '%s\n' "$HOME" ;;
    '~/'*) printf '%s\n' "$HOME/${value#\~/}" ;;
    *) printf '%s\n' "$value" ;;
  esac
}

path_dedupe() {
  local input=$1 entry out=''
  local IFS=:
  for entry in $input; do
    [ -n "$entry" ] || continue
    case ":$out:" in
      *":$entry:"*) continue ;;
    esac
    if [ -z "$out" ]; then
      out=$entry
    else
      out=$out:$entry
    fi
  done
  printf '%s\n' "$out"
}

path_prepend() {
  local dir=$1 rest=${2-}
  path_dedupe "$dir:$rest"
}

path_append() {
  local dir=$1 rest=${2-}
  path_dedupe "$rest:$dir"
}

path_has() {
  local dir=$1
  case ":$PATH:" in
    *":$dir:"*) return 0 ;;
  esac
  return 1
}

path_entries_from_config() {
  local config=$1 line value mode require
  if [ ! -r "$config" ]; then
    printf 'path: cannot read config %s\n' "$config" >&2
    return 1
  fi
  while IFS= read -r line; do
    case $line in
      *'"path"'*) ;;
      *) continue ;;
    esac
    value=$(printf '%s\n' "$line" | sed -n 's/.*"path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    mode=$(printf '%s\n' "$line" | sed -n 's/.*"mode"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    require=$(printf '%s\n' "$line" | sed -n 's/.*"require_dir"[[:space:]]*:[[:space:]]*\(true\|false\).*/\1/p')
    [ -n "$value" ] || continue
    printf '%s\t%s\t%s\n' "$value" "${mode:-prepend}" "${require:-true}"
  done <"$config"
}

path_apply_config() {
  local config=${1:-$(path_config_default)}
  local entry mode require expanded
  while IFS=$'\t' read -r entry mode require; do
    expanded=$(path_expand "$entry")
    if [ "$require" = true ] && [ ! -d "$expanded" ]; then
      continue
    fi
    case $mode in
      append) PATH=$(path_append "$expanded" "$PATH") ;;
      *) PATH=$(path_prepend "$expanded" "$PATH") ;;
    esac
  done < <(path_entries_from_config "$config")
  export PATH
}
