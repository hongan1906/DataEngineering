"""Unpack the raw files from one uploaded zip, so nobody has to upload a thousand small files."""
import shutil
import zipfile
from pathlib import Path


def unpack_raw(zip_path, target):
    """Copy every new raw/*.json.gz from the zip into target. Returns the number of new files."""
    target, new = Path(target), 0
    with zipfile.ZipFile(zip_path) as z:
        for name in z.namelist():
            path = Path(name)
            if path.parent.name != "raw" or not name.endswith(".json.gz") or (target / path.name).exists():
                continue
            with z.open(name) as source, open(target / path.name, "wb") as out:
                shutil.copyfileobj(source, out)
            new += 1
    return new
