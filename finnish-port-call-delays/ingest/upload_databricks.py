"""Copy new raw files to a Unity Catalog volume. Only needed for the Databricks version.

Set DATABRICKS_HOST and DATABRICKS_TOKEN first, then:
    python -m ingest.upload_databricks
"""
import argparse
from pathlib import Path

VOLUME = "/Volumes/workspace/port_calls_bronze/raw"


def upload(raw_dir="raw", volume=VOLUME, client=None):
    if client is None:
        from databricks.sdk import WorkspaceClient

        client = WorkspaceClient()
    existing = {f.name for f in client.files.list_directory_contents(volume)}
    new = [f for f in sorted(Path(raw_dir).glob("*.json.gz")) if f.name not in existing]
    for f in new:
        with f.open("rb") as body:
            client.files.upload(f"{volume}/{f.name}", body, overwrite=True)
    print(f"{len(new)} files uploaded to {volume}")
    return len(new)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--raw-dir", default="raw")
    p.add_argument("--volume", default=VOLUME)
    a = p.parse_args()
    upload(a.raw_dir, a.volume)
