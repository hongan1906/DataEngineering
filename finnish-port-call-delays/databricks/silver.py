"""PySpark transformations. Kept outside the notebook so they can be unit tested."""
from pyspark.sql import DataFrame, Window
from pyspark.sql import functions as F

AREA = """struct<portAreaCode:string, portAreaName:string, berthCode:string, berthName:string,
  eta:string, etaTimestamp:string, etaSource:string, ata:string, ataTimestamp:string, ataSource:string,
  etd:string, atd:string>"""

# Only the fields the project needs. An explicit schema is faster than letting Spark guess,
# and the load does not change when the API adds a field.
PORT_CALLS_SCHEMA = f"""portCalls array<struct<portCallId:bigint, portCallTimestamp:string, portToVisit:string,
  prevPort:string, nextPort:string, vesselName:string, imoLloyds:bigint, mmsi:bigint, nationality:string,
  vesselTypeCode:bigint, portAreaDetails:array<{AREA}>>>"""
PORTS_SCHEMA = """ssnLocations struct<features:array<struct<locode:string,
  properties:struct<locationName:string, country:string>>>>"""
CODES_SCHEMA = "vesselTypes array<struct<code:string, descriptionEn:string>>"


def bronze_port_calls(raw: DataFrame) -> DataFrame:
    """One row per port call and file, still nested. Needs a source_file column."""
    return raw.select("source_file", F.explode("portCalls").alias("c")).select("c.*", "source_file")


def silver_port_call_areas(bronze: DataFrame) -> DataFrame:
    """One row per port call and port area, typed, newest version only."""
    flat = bronze.select("*", F.posexplode("portAreaDetails").alias("pos", "a")).select(
        F.col("portCallId").alias("port_call_id"),
        (F.col("pos") + 1).cast("bigint").alias("area_no"),
        F.col("portToVisit").alias("port_code"),
        F.col("prevPort").alias("prev_port_code"),
        F.col("nextPort").alias("next_port_code"),
        F.col("vesselName").alias("vessel_name"),
        F.col("imoLloyds").alias("imo"),
        "mmsi",
        "nationality",
        F.col("vesselTypeCode").alias("vessel_type_code"),
        F.col("a.portAreaCode").alias("port_area_code"),
        F.col("a.portAreaName").alias("port_area_name"),
        F.col("a.berthCode").alias("berth_code"),
        F.col("a.berthName").alias("berth_name"),
        F.to_timestamp("a.eta").alias("eta"),
        F.to_timestamp("a.etaTimestamp").alias("eta_updated_at"),
        F.col("a.etaSource").alias("eta_source"),
        F.to_timestamp("a.ata").alias("ata"),
        F.to_timestamp("a.ataTimestamp").alias("ata_updated_at"),
        F.col("a.ataSource").alias("ata_source"),
        F.to_timestamp("a.etd").alias("etd"),
        F.to_timestamp("a.atd").alias("atd"),
        F.to_timestamp("portCallTimestamp").alias("port_call_updated_at"),
        "source_file",
    )
    newest = Window.partitionBy("port_call_id", "area_no").orderBy(
        F.col("port_call_updated_at").desc_nulls_last(), F.col("source_file").desc()
    )
    return flat.withColumn("rn", F.row_number().over(newest)).filter("rn = 1").drop("rn")


def silver_ports(raw: DataFrame) -> DataFrame:
    return raw.select(F.explode("ssnLocations.features").alias("f")).select(
        F.col("f.locode").alias("port_code"),
        F.col("f.properties.locationName").alias("port_name"),
        F.col("f.properties.country").alias("country"),
    ).distinct()


def silver_vessel_types(raw: DataFrame) -> DataFrame:
    return raw.select(F.explode("vesselTypes").alias("t")).select(
        F.col("t.code").cast("bigint").alias("vessel_type_code"), F.col("t.descriptionEn").alias("vessel_type")
    ).distinct()
