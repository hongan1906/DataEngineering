# Course 6 — Linux & Bash cheat sheet

## Navigation and files
```bash
pwd; ls -la; cd ~/project; cd ..
mkdir -p a/b; touch f.txt; cp src dst; cp -r dir1 dir2; mv old new; rm f; rm -r dir
find . -name "*.csv" -mtime -1        # CSV files changed in last 24h
du -sh dir; df -h                      # sizes / disk
```

## Viewing and searching
```bash
cat f; less f; head -n 5 f; tail -n 20 f; tail -f app.log
wc -l f                                # line count
grep -i "error" app.log; grep -v "^#" conf; grep -c "x" f; grep -r "TODO" .
```

## Text processing
```bash
cut -d',' -f1,3 data.csv               # columns 1 and 3
cut -c1-10 fixed.txt                   # characters 1-10
tr 'a-z' 'A-Z' < f                     # upper-case
tr -d '\r' < win.txt > unix.txt        # remove Windows CR
tr -s ' ' < f                          # squeeze repeated spaces
sort f; sort -t',' -k2 -n f; sort -u f
uniq -c                                # count adjacent duplicates (sort first)
paste -d',' a.csv b.csv                # join files side by side
sed 's/old/new/g' f                    # replace
awk -F',' '{print $1, $3}' f           # print fields
awk -F',' '$3 > 100' f                 # filter rows
sort f | uniq -c | sort -rn | head     # top values
```

## Redirection
```bash
cmd > out.txt; cmd >> out.txt; cmd 2> err.txt; cmd &> all.txt; cmd < in.txt
```

## Permissions and processes
```bash
chmod +x script.sh; chmod 755 script.sh; chown user:group f
ps aux | grep python; top; kill 1234; jobs; cmd &
```

## Archives and network
```bash
tar -czvf backup.tar.gz dir/           # create
tar -xzvf backup.tar.gz -C target/     # extract
tar -tf backup.tar                     # list contents
zip -r a.zip dir; unzip a.zip
curl -O https://example.com/data.csv;  wget https://example.com/data.csv
```

## Script template
```bash
#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <target_dir> <dest_dir>" >&2
  exit 1
fi

target="$1"
dest="$2"
ts=$(date +%s)                          # epoch timestamp
backup="backup-${ts}.tar.gz"
yesterday=$((ts - 24*60*60))

files=()
for f in "$target"/*; do
  if [[ -f "$f" && $(date -r "$f" +%s) -gt $yesterday ]]; then
    files+=("$f")
  fi
done

tar -czf "$backup" "${files[@]}"
mv "$backup" "$dest/"
echo "Backed up ${#files[@]} files to $dest/$backup"
```

## Conditions, loops, functions
```bash
if [[ -f "$f" ]]; then echo file; elif [[ -d "$f" ]]; then echo dir; fi
[[ "$a" == "$b" ]]; [[ $n -gt 5 ]]       # -eq -ne -lt -le -gt -ge
for i in {1..5}; do echo $i; done
while read -r line; do echo "$line"; done < f.txt
greet() { echo "Hello $1"; }; greet An
```

## cron
```text
# m  h  dom mon dow  command
  0  2  *   *   *    /home/an/backup.sh /home/an/data /home/an/backups
 */15 * *   *   1-5  /home/an/check.sh        # every 15 min on weekdays
```
`crontab -e` edit · `crontab -l` list · `crontab -r` remove all
