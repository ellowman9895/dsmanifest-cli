#!/usr/bin/env bash
# Smoke tests for dsmanifest against a throwaway dataset directory.

set -u

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$REPO_ROOT/bin/dsmanifest"
CONFIG="$REPO_ROOT/config/manifest.yml"
failures=0

pass() { printf 'ok - %s\n' "$1"; }
fail() { printf 'not ok - %s\n' "$1"; failures=$((failures + 1)); }

make_dataset() {
  local dir="$1"
  mkdir -p "$dir/shards"
  printf 'id,label\n1,cat\n' > "$dir/shards/a.csv"
  printf 'id,label\n2,dog\n' > "$dir/shards/b.csv"
  printf 'scratch notes\n' > "$dir/shards/notes.txt"
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
make_dataset "$tmp/data"

out=$("$BIN" --root "$tmp/data" --config "$CONFIG" --dry-run 2>/dev/null)
case "$out" in
  *'"shard_count": 2'*) pass "counts two csv shards" ;;
  *) fail "counts two csv shards" ;;
esac
case "$out" in
  *'"algorithm": "sha256"'*) pass "reads algorithm from config" ;;
  *) fail "reads algorithm from config" ;;
esac
case "$out" in
  *'"path": "shards/a.csv"'*) pass "emits relative shard paths" ;;
  *) fail "emits relative shard paths" ;;
esac

"$BIN" --root "$tmp/data" --config "$CONFIG" --output "$tmp/manifest.json" >/dev/null 2>&1
if [ -s "$tmp/manifest.json" ] && grep -q '"digest"' "$tmp/manifest.json"; then
  pass "writes manifest with digests"
else
  fail "writes manifest with digests"
fi

"$BIN" --root "$tmp/data" --algo crc99 >/dev/null 2>&1
if [ "$?" -eq 2 ]; then
  pass "rejects unsupported algorithm"
else
  fail "rejects unsupported algorithm"
fi

mkdir -p "$tmp/empty"
"$BIN" --root "$tmp/empty" --config "$CONFIG" >/dev/null 2>&1
if [ "$?" -eq 2 ]; then
  pass "rejects empty dataset"
else
  fail "rejects empty dataset"
fi

if [ "$failures" -eq 0 ]; then
  printf 'all tests passed\n'
  exit 0
fi
printf '%d test(s) failed\n' "$failures"
exit 1
