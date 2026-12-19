from pathlib import Path
import sqlite3
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import banks_project as bp  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
HTML = (ROOT / "data/sample/banks.html").read_text()


def test_extract_reads_market_cap_table():
    df = bp.extract(HTML, bp.TABLE_COLUMNS)
    assert list(df.columns) == ["Name", "MC_USD_Billion"]
    assert len(df) == 10
    assert df.iloc[0]["MC_USD_Billion"] == 432.92


def test_transform_adds_currencies():
    df = bp.transform(bp.extract(HTML, bp.TABLE_COLUMNS), ROOT / "data/sample/exchange_rate.csv")
    first = df.iloc[0]
    assert first["MC_GBP_Billion"] == round(432.92 * 0.8, 2)
    assert first["MC_EUR_Billion"] == round(432.92 * 0.93, 2)
    assert first["MC_INR_Billion"] == round(432.92 * 82.95, 2)


def test_load_to_db_roundtrip():
    df = bp.transform(bp.extract(HTML, bp.TABLE_COLUMNS), ROOT / "data/sample/exchange_rate.csv")
    conn = sqlite3.connect(":memory:")
    bp.load_to_db(df, conn, "t")
    assert conn.execute("SELECT COUNT(*) FROM t").fetchone()[0] == 10


def test_etl_lab_combines_three_formats(tmp_path):
    import etl_code
    df = etl_code.transform(etl_code.extract(ROOT / "data/sample/people", tmp_path / "x.csv"))
    assert len(df) == 6
    assert df.loc[df.name == "alex", "height"].item() == round(65.78 * 0.0254, 2)
