# Databricks notebook source
# MAGIC %md
# MAGIC # Finnish port calls: raw files → Bronze → Silver
# MAGIC Reads the JSON files from a Unity Catalog volume and writes Delta tables. dbt builds the Gold layer from Silver.
# MAGIC
# MAGIC Source: Fintraffic / digitraffic.fi, CC BY 4.0

# COMMAND ----------

dbutils.widgets.text("catalog", "workspace")
catalog = dbutils.widgets.get("catalog")

spark.conf.set("spark.sql.session.timeZone", "UTC")
for schema in ("port_calls_bronze", "port_calls_silver"):
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {catalog}.{schema}")
spark.sql(f"CREATE VOLUME IF NOT EXISTS {catalog}.port_calls_bronze.raw")
raw = f"/Volumes/{catalog}/port_calls_bronze/raw"

# COMMAND ----------

# MAGIC %md
# MAGIC Run the cell above once, upload the raw files (`python -m ingest.upload_databricks`), then run the rest.

# COMMAND ----------

import silver
from pyspark.sql import functions as F


def read_json(name, schema):
    return spark.read.schema(schema).option("multiLine", True).json(f"{raw}/{name}")


files = read_json("port_calls_*.json.gz", silver.PORT_CALLS_SCHEMA).withColumn(
    "source_file", F.col("_metadata.file_name")
)
bronze = f"{catalog}.port_calls_bronze.port_calls"
silver.bronze_port_calls(files).withColumn("loaded_at", F.current_timestamp()).write.mode("overwrite").option(
    "overwriteSchema", True
).saveAsTable(bronze)

# COMMAND ----------

tables = {
    "port_call_areas": silver.silver_port_call_areas(spark.table(bronze)),
    "ports": silver.silver_ports(read_json("ports.json.gz", silver.PORTS_SCHEMA)),
    "vessel_types": silver.silver_vessel_types(read_json("code-descriptions.json.gz", silver.CODES_SCHEMA)),
}
for name, df in tables.items():
    df.write.mode("overwrite").option("overwriteSchema", True).saveAsTable(f"{catalog}.port_calls_silver.{name}")

# COMMAND ----------

# Stop here if something is wrong, so dbt never builds on bad data.
areas = spark.table(f"{catalog}.port_calls_silver.port_call_areas")
total = areas.count()
assert total > 0, "Silver is empty: are the raw files in the volume?"
assert total == areas.select("port_call_id", "area_no").distinct().count(), "Duplicate keys in Silver"
display(areas.groupBy(F.date_trunc("month", "ata").alias("month")).count().orderBy("month"))
