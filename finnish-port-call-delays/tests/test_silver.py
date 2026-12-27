import duckdb
import pytest

from ingest.load_duckdb import COLUMNS

KEY = "port_call_id, area_no"


def test_keys_are_unique_and_newest_version_wins(db):
    con = duckdb.connect(str(db), read_only=True)
    t = "port_calls_silver.port_call_areas"
    total, unique = con.execute(f"select count(*), count(distinct ({KEY})) from {t}").fetchone()
    assert total == unique > 0
    assert con.execute(f"select count(*) from {t} where vessel_name = 'Newest version'").fetchone()[0] >= 24


def test_spark_and_duckdb_build_the_same_silver_tables(db, raw):
    pytest.importorskip("pyspark")
    from pyspark.sql import SparkSession
    from pyspark.sql import functions as F

    import silver

    spark = (SparkSession.builder.master("local[2]").config("spark.sql.session.timeZone", "UTC")
             .config("spark.sql.shuffle.partitions", 2).config("spark.ui.enabled", False).getOrCreate())

    def read(name, schema):
        return spark.read.schema(schema).option("multiLine", True).json(f"{raw}/{name}")

    files = read("port_calls_*.json.gz", silver.PORT_CALLS_SCHEMA).withColumn("source_file", F.col("_metadata.file_name"))
    built = {
        "port_call_areas": silver.silver_port_call_areas(silver.bronze_port_calls(files)),
        "ports": silver.silver_ports(read("ports.json.gz", silver.PORTS_SCHEMA)),
        "vessel_types": silver.silver_vessel_types(read("code-descriptions.json.gz", silver.CODES_SCHEMA)),
    }
    assert built["port_call_areas"].columns == list(COLUMNS)
    con = duckdb.connect(str(db), read_only=True)
    for name, df in built.items():
        text = [F.col(c).cast("string") for c in df.columns]
        from_spark = sorted(tuple(str(v) for v in r) for r in df.select(text).collect())
        cols = ", ".join(f"cast({c} as varchar)" for c in df.columns)
        from_duckdb = sorted(tuple(str(v) for v in r) for r in
                             con.execute(f"select {cols} from port_calls_silver.{name}").fetchall())
        assert from_spark == from_duckdb, name
    spark.stop()
