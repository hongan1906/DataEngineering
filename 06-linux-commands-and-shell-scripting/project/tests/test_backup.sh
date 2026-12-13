#!/usr/bin/env bash
# Self-contained test: one fresh file and one 2-day-old file; only the fresh one is archived.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/src" "$tmp/dst"
echo new > "$tmp/src/new.txt"
echo old > "$tmp/src/old.txt"; touch -d '2 days ago' "$tmp/src/old.txt"

"$here/backup.sh" "$tmp/src" "$tmp/dst" >/dev/null
archive=$(ls "$tmp/dst"/backup-*.tar.gz)
contents=$(tar -tzf "$archive")
[[ "$contents" == "new.txt" ]] && echo "PASS: only new.txt archived" || { echo "FAIL: got $contents"; exit 1; }

if "$here/backup.sh" "$tmp/src" 2>/dev/null; then echo "FAIL: accepted 1 argument"; exit 1; else echo "PASS: rejects wrong argument count"; fi
