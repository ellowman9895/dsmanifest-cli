#!/usr/bin/env bash
# Shared helpers for hashing dataset shards and emitting JSON manifests.

set -u

DSM_MANIFEST_VERSION=1

dsm_die() {
  printf 'dsmanifest: %s\n' "$1" >&2
  exit 2
}

dsm_supported_algo() {
  case "$1" in
    sha256|sha1|md5) return 0 ;;
    *) return 1 ;;
  esac
}

dsm_config_get() {
  # dsm_config_get <yaml-file> <key> <fallback>
  local file="$1" key="$2" fallback="$3" value=""
  if [ -f "$file" ]; then
    value=$(awk -v k="$key" '
      /^[[:space:]]*#/ { next }
      {
        line = $0
        sub(/#.*/, "", line)
        idx = index(line, ":")
        if (idx == 0) next
        name = substr(line, 1, idx - 1)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
        if (name != k) next
        val = substr(line, idx + 1)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", val)
        gsub(/^"|"$/, "", val)
        print val
        exit
      }
    ' "$file")
  fi
  if [ -n "$value" ]; then
    printf '%s' "$value"
  else
    printf '%s' "$fallback"
  fi
}

dsm_json_escape() {
  printf '%s' "$1" | sed -e 's/"/\\"/g'
}

dsm_hash_file() {
  # dsm_hash_file <algorithm> <path>
  local algo="$1" path="$2"
  case "$algo" in
    sha256) sha256sum "$path" | awk '{print $1}' ;;
    sha1) sha1sum "$path" | awk '{print $1}' ;;
    md5) md5sum "$path" | awk '{print $1}' ;;
    *) return 1 ;;
  esac
}

dsm_collect() {
  # dsm_collect <root> <include-glob>
  local root="$1" pattern="$2"
  find "$root" -type f -name "$pattern" | LC_ALL=C sort
}

dsm_emit_manifest() {
  # dsm_emit_manifest <root> <algorithm>; reads shard paths from stdin
  local root="$1" algo="$2" path rel digest size count=0 total=0 first=1
  printf '{\n'
  printf '  "manifest_version": %s,\n' "$DSM_MANIFEST_VERSION"
  printf '  "algorithm": "%s",\n' "$algo"
  printf '  "root": "%s",\n' "$(dsm_json_escape "$root")"
  printf '  "shards": [\n'
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    rel=${path#"$root"/}
    digest=$(dsm_hash_file "$algo" "$path") || return 1
    size=$(wc -c < "$path" | tr -d ' ')
    count=$((count + 1))
    total=$((total + size))
    if [ "$first" -eq 1 ]; then
      first=0
    else
      printf ',\n'
    fi
    printf '    {"path": "%s", "bytes": %s, "digest": "%s"}' \
      "$(dsm_json_escape "$rel")" "$size" "$digest"
  done
  printf '\n  ],\n'
  printf '  "shard_count": %s,\n' "$count"
  printf '  "total_bytes": %s\n' "$total"
  printf '}\n'
}
