import zipfile


def test_only_raw_files_are_unpacked_once(tmp_path):
    from unpack import unpack_raw

    archive, target = tmp_path / "data.zip", tmp_path / "volume"
    target.mkdir()
    with zipfile.ZipFile(archive, "w") as z:
        z.writestr("raw/port_calls_2025-01-01.json.gz", b"a")
        z.writestr("raw/ports.json.gz", b"b")
        z.writestr("exports/dim_port.csv", b"c")
    assert unpack_raw(archive, target) == 2
    assert sorted(f.name for f in target.iterdir()) == ["port_calls_2025-01-01.json.gz", "ports.json.gz"]
    assert unpack_raw(archive, target) == 0
