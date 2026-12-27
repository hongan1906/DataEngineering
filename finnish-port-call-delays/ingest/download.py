"""Bronze: download Finnish port calls, one untouched JSON file per arrival day.

Source: Fintraffic / digitraffic.fi, licence CC BY 4.0.

    python -m ingest.download --start 2025-01-01 --end 2025-01-07

Safe to stop and run again: days already on disk are skipped.
"""
import argparse
import gzip
import json
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

BASE = "https://meri.digitraffic.fi/api/port-call/v1"
LOOKUPS = ("ports", "code-descriptions")


def fetch(path, params=None, base=BASE):
    """GET one endpoint. Retries rate limits, server errors and network problems."""
    url = f"{base}/{path}" + ("?" + urllib.parse.urlencode(params) if params else "")
    req = urllib.request.Request(
        url, headers={"Accept-Encoding": "gzip", "Digitraffic-User": "hongan1906/port-call-delays"}
    )
    error = None
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                body = r.read()
                if r.headers.get("Content-Encoding") == "gzip":
                    body = gzip.decompress(body)
                return json.loads(body)
        except urllib.error.HTTPError as e:
            if e.code != 429 and e.code < 500:
                raise  # a wrong request will not fix itself
            error = e
        except (urllib.error.URLError, TimeoutError, ConnectionError) as e:
            error = e
        time.sleep(2**attempt)
    raise RuntimeError(f"Gave up on {url}: {error}")


def save(path, data):
    """Write to a temporary name first, so a half-written file never counts as done."""
    tmp = path.with_suffix(".tmp")
    tmp.write_bytes(gzip.compress(json.dumps(data).encode()))
    tmp.replace(path)


def download(start, end, raw_dir="raw", base=BASE, pause=1.0):
    """Download every arrival day from start to end (inclusive). Returns the number of new files."""
    raw = Path(raw_dir)
    raw.mkdir(parents=True, exist_ok=True)
    end = min(end, datetime.now(timezone.utc).date() - timedelta(days=1))  # today is not complete yet
    for name in LOOKUPS:
        f = raw / f"{name}.json.gz"
        if not f.exists():
            save(f, fetch(name, base=base))
    new, day = 0, start
    while day <= end:
        f = raw / f"port_calls_{day}.json.gz"
        if not f.exists():
            data = fetch(
                "port-calls",
                {"ataFrom": f"{day}T00:00:00Z", "ataTo": f"{day + timedelta(days=1)}T00:00:00Z"},
                base=base,
            )
            if "portCalls" not in data:
                raise RuntimeError(f"Unexpected response for {day}: keys {sorted(data)}")
            save(f, data)
            new += 1
            print(f"{day}: {len(data['portCalls'])} port calls", flush=True)
            time.sleep(pause)
        day += timedelta(days=1)
    return new


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--start", type=date.fromisoformat, required=True)
    p.add_argument("--end", type=date.fromisoformat, required=True)
    p.add_argument("--raw-dir", default="raw")
    a = p.parse_args()
    print(download(a.start, a.end, a.raw_dir), "new files")
