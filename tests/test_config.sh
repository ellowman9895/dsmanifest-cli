#!/usr/bin/env bash
# Checks YAML default resolution in lib/manifest.sh.

set -u

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=../lib/manifest.sh
. "$REPO_ROOT/lib/manifest.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/defaults.yml" <<'YAML'
# comment line
algorithm: sha1
output: "out/manifest.json"
YAML

if [ "$(dsm_config_get "$tmp/defaults.yml" algorithm md5)" != "sha1" ]; then
  printf 'configured value not used\n' >&2
  exit 1
fi
if [ "$(dsm_config_get "$tmp/defaults.yml" output none)" != "out/manifest.json" ]; then
  printf 'quoted value not unquoted\n' >&2
  exit 1
fi
if [ "$(dsm_config_get "$tmp/missing.yml" include '*.csv')" != "*.csv" ]; then
  printf 'missing file did not fall back\n' >&2
  exit 1
fi
if [ "$(dsm_config_get "$tmp/defaults.yml" absent fallback)" != "fallback" ]; then
  printf 'absent key did not fall back\n' >&2
  exit 1
fi

printf 'config tests passed\n'
