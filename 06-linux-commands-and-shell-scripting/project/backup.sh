#!/usr/bin/env bash
# backup.sh — archive files changed in the last 24 hours and move the archive to a destination.
#
# Usage:  ./backup.sh <target_directory> <destination_directory>
# Example cron entry (every day at 00:00):
#   0 0 * * * /home/an/backup.sh /home/an/important-documents /home/an/backups
set -euo pipefail

# 1. Check arguments
if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <target_directory> <destination_directory>" >&2
  exit 1
fi
if [[ ! -d "$1" || ! -d "$2" ]]; then
  echo "Error: both arguments must be existing directories" >&2
  exit 1
fi

# 2. Absolute paths, so the script works no matter where cron starts it
targetDirectory=$(cd "$1" && pwd)
destinationDirectory=$(cd "$2" && pwd)
echo "Target directory:      $targetDirectory"
echo "Destination directory: $destinationDirectory"

# 3. Timestamps (seconds since epoch)
currentTS=$(date +%s)
yesterdayTS=$((currentTS - 24 * 60 * 60))
backupFileName="backup-${currentTS}.tar.gz"

# 4. Collect regular files modified in the last 24 hours (top level of target)
cd "$targetDirectory"
toBackup=()
for file in *; do
  [[ -f "$file" ]] || continue
  if (( $(date -r "$file" +%s) > yesterdayTS )); then
    toBackup+=("$file")
  fi
done

if (( ${#toBackup[@]} == 0 )); then
  echo "No files changed in the last 24 hours — nothing to back up."
  exit 0
fi

# 5. Archive and move
tar -czf "$backupFileName" "${toBackup[@]}"
mv "$backupFileName" "$destinationDirectory/"
echo "Backed up ${#toBackup[@]} file(s) to $destinationDirectory/$backupFileName"
