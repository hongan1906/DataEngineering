# Automated Backup Script (Bash + cron)

Final project for *Hands-on Introduction to Linux Commands and Shell Scripting*, IBM / Coursera.

> **Note:** I rebuilt this script after finishing the course, because the lab environment wasn't saved. It follows the course brief and is tested, but it is not the exact file I submitted (graded 75%, AI-graded option).

## What it does
[`backup.sh`](backup.sh) takes a **target** directory and a **destination** directory and:
1. checks that it got exactly two existing directories,
2. turns them into absolute paths (cron starts scripts from a different working directory),
3. finds regular files in the target **modified in the last 24 hours** (`date -r file +%s` compared with now − 86,400 s),
4. archives them into `backup-<epoch>.tar.gz` and moves the archive to the destination.

## Run
```bash
chmod +x backup.sh
./backup.sh ~/important-documents ~/backups
```

## Schedule with cron
```bash
crontab -e
# every day at midnight
0 0 * * * /home/an/backup.sh /home/an/important-documents /home/an/backups >> /home/an/backup.log 2>&1
crontab -l      # check it's there
```
For testing, `*/1 * * * *` runs it every minute.

## Test
```bash
bash tests/test_backup.sh
# PASS: only new.txt archived
# PASS: rejects wrong argument count
```
The test makes one fresh file and one file dated two days ago, then checks that only the fresh file ends up in the archive.

## Concepts used
Shebang · `set -euo pipefail` · positional arguments `$1 $2 $#` · `[[ ]]` tests · arrays · `for` loop with glob · arithmetic `$(( ))` · command substitution `$( )` · `tar -czf` · `mv` · cron syntax.
