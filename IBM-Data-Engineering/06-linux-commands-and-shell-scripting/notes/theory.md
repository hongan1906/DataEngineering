# Course 6 — Hands-on Introduction to Linux Commands and Shell Scripting: theory review

## 1. Linux architecture
- **Hardware → kernel → shell → applications/user**.
- **Kernel**: manages memory, processes, devices. **Shell**: interprets your commands (Bash is the default on most distros).
- **Filesystem**: one tree starting at `/`. Important dirs: `/home` (users), `/bin` `/usr/bin` (programs), `/etc` (config), `/var` (logs, data), `/tmp`.
- **Absolute path** starts at `/`; **relative path** starts at the current directory (`.` current, `..` parent, `~` home).

## 2. Files, permissions, ownership
- `ls -l` shows `-rwxr-xr--`: type, then **owner / group / others** × **read / write / execute**.
- Octal: r=4, w=2, x=1 → `chmod 755 script.sh` = rwx for owner, r-x for group and others.
- A script needs **execute** permission to run as `./script.sh`.

## 3. Text processing and pipes
- Everything is text streams: **stdin (0)**, **stdout (1)**, **stderr (2)**.
- **Pipe** `|` sends stdout of one command into the next — the basis of shell ETL.
- **Redirection**: `>` overwrite, `>>` append, `<` input, `2>` errors, `&>` both.
- Filters: `cut`, `tr`, `sort`, `uniq`, `wc`, `grep`, `head`, `tail`, `paste`, `sed`, `awk`.

## 4. Shell scripting concepts
- **Shebang** `#!/bin/bash` on line 1 tells the system which interpreter to use.
- **Variables**: `name=value` (no spaces); use with `$name`. Quote them: `"$name"`.
- **Command substitution**: `$(command)`.
- **Arguments**: `$1`, `$2`, …, `$#` count, `$@` all.
- **Exit status** `$?`: 0 = success. `set -euo pipefail` makes scripts stop on errors.
- **Conditions** with `[ ]` / `[[ ]]`, **loops** `for` / `while`, **functions**.
- **Metacharacters**: `*` and `?` wildcards, `#` comment, `;` command separator, quoting (`'...'` literal, `"..."` expands variables).

## 5. Scheduling with cron
- `crontab -e` to edit, `crontab -l` to list.
- Format: `minute hour day-of-month month day-of-week command`.
- Example: `0 2 * * * /home/user/backup.sh` runs every day at 02:00. Use absolute paths in cron.

## 6. Networking and archiving
- `curl` / `wget` download data; `ping`, `hostname`, `ifconfig`/`ip`.
- `tar -czf` create gzip archive, `tar -xzf` extract; `zip` / `unzip`.

## 7. ETL with the shell
Typical one-liner flow: download → extract columns → clean → load.
```
curl ... | cut -d',' -f1,4 | tr 'a-z' 'A-Z' > clean.csv
```
Then load into PostgreSQL with `psql -c "\copy ..."`. This is the base for course 8.

## Course project
**Backup script** (`backup.sh`): takes a target directory and a destination directory, finds files modified in the last 24 hours, archives them into `backup-[timestamp].tar.gz`, moves it to the destination, and is scheduled with **cron** to run daily.

## Interview questions
1. **What does `chmod 755` mean?** Owner rwx, group r-x, others r-x.
2. **`>` vs `>>`?** Overwrite vs append.
3. **What does a pipe do?** Connects stdout of one command to stdin of the next.
4. **How do you schedule a script daily at 2 am?** cron: `0 2 * * * /path/script.sh`.
5. **How do you make a Bash script fail fast?** `set -euo pipefail` and check exit codes.
