import argparse
import sys

from pyspark.sql import SparkSession
from pyspark.sql.functions import col, get_json_object, max as spark_max, min as spark_min


REQUIRED_COLUMNS = [
    "kafka_topic",
    "kafka_partition",
    "kafka_offset",
    "kafka_timestamp",
    "raw_value",
    "debezium_op",
    "source_table",
    "bronze_ingested_at",
    "ingest_date",
]

VALID_DEBEZIUM_OPS = ["c", "u", "d", "r"]


def parse_args():
    parser = argparse.ArgumentParser(description="Validate Bronze Parquet output.")
    parser.add_argument(
        "--path",
        default="data/bronze/cdc_events",
        help="Bronze Parquet path to validate.",
    )
    parser.add_argument(
        "--expected-tables",
        default="user_events,products_inventory",
        help="Comma-separated source_table values allowed in Bronze.",
    )
    parser.add_argument(
        "--allow-empty",
        action="store_true",
        help="Allow an empty Bronze dataset.",
    )
    return parser.parse_args()


def count_nulls(df, column_name):
    return df.where(col(column_name).isNull()).count()


def main():
    args = parse_args()
    expected_tables = {
        table.strip() for table in args.expected_tables.split(",") if table.strip()
    }

    spark = SparkSession.builder.appName("validate-bronze-output").getOrCreate()
    spark.sparkContext.setLogLevel("WARN")

    failures = []

    try:
        df = spark.read.parquet(args.path)
    except Exception as exc:
        print(f"FAILED: Cannot read Bronze path: {args.path}")
        print(exc)
        spark.stop()
        return 1

    total_rows = df.count()
    print(f"Bronze path: {args.path}")
    print(f"Total rows: {total_rows}")

    if total_rows == 0 and not args.allow_empty:
        failures.append("Bronze dataset is empty.")

    missing_columns = [name for name in REQUIRED_COLUMNS if name not in df.columns]
    if missing_columns:
        failures.append(f"Missing required columns: {missing_columns}")

    for column_name in REQUIRED_COLUMNS:
        if column_name in df.columns:
            null_count = count_nulls(df, column_name)
            print(f"Nulls in {column_name}: {null_count}")
            if null_count:
                failures.append(f"{column_name} has {null_count} null rows.")

    if "debezium_op" in df.columns:
        invalid_ops = df.where(~col("debezium_op").isin(VALID_DEBEZIUM_OPS))
        invalid_ops_count = invalid_ops.count()
        print(f"Invalid Debezium op rows: {invalid_ops_count}")
        if invalid_ops_count:
            failures.append(f"Invalid Debezium op rows: {invalid_ops_count}")
            invalid_ops.select("debezium_op", "raw_value").show(10, truncate=120)

    if "raw_value" in df.columns:
        parsed_op = get_json_object(col("raw_value"), "$.op")
        json_parse_failures = df.where(col("raw_value").isNotNull() & parsed_op.isNull())
        json_parse_failure_count = json_parse_failures.count()
        print(f"Raw JSON parse failures: {json_parse_failure_count}")
        if json_parse_failure_count:
            failures.append(f"Raw JSON parse failures: {json_parse_failure_count}")
            json_parse_failures.select("raw_value").show(10, truncate=120)

    if {"raw_value", "debezium_op"}.issubset(df.columns):
        parsed_op = get_json_object(col("raw_value"), "$.op")
        op_mismatches = df.where(col("debezium_op") != parsed_op)
        op_mismatch_count = op_mismatches.count()
        print(f"Debezium op mismatch rows: {op_mismatch_count}")
        if op_mismatch_count:
            failures.append(f"Debezium op mismatch rows: {op_mismatch_count}")
            op_mismatches.select("debezium_op", "raw_value").show(10, truncate=120)

    if "source_table" in df.columns and expected_tables:
        unexpected_tables = df.where(~col("source_table").isin(sorted(expected_tables)))
        unexpected_tables_count = unexpected_tables.count()
        print(f"Unexpected source_table rows: {unexpected_tables_count}")
        if unexpected_tables_count:
            failures.append(f"Unexpected source_table rows: {unexpected_tables_count}")
            unexpected_tables.groupBy("source_table").count().show(truncate=False)

    if {"kafka_topic", "kafka_partition", "kafka_offset"}.issubset(df.columns):
        duplicate_offsets = (
            df.groupBy("kafka_topic", "kafka_partition", "kafka_offset")
            .count()
            .where("count > 1")
        )
        duplicate_offsets_count = duplicate_offsets.count()
        print(f"Duplicate Kafka offsets: {duplicate_offsets_count}")
        if duplicate_offsets_count:
            failures.append(f"Duplicate Kafka offsets: {duplicate_offsets_count}")
            duplicate_offsets.orderBy(
                "kafka_topic", "kafka_partition", "kafka_offset"
            ).show(20, truncate=False)

    print("Counts by source_table:")
    if "source_table" in df.columns:
        df.groupBy("source_table").count().orderBy("source_table").show(truncate=False)

    print("Counts by ingest_date:")
    if "ingest_date" in df.columns:
        df.groupBy("ingest_date").count().orderBy("ingest_date").show(truncate=False)

    print("Counts by source_table and operation:")
    if {"source_table", "debezium_op"}.issubset(df.columns):
        df.groupBy("source_table", "debezium_op").count().orderBy(
            "source_table", "debezium_op"
        ).show(truncate=False)

    print("Kafka offset summary:")
    if {"kafka_topic", "kafka_partition", "kafka_offset"}.issubset(df.columns):
        df.groupBy("kafka_topic", "kafka_partition").agg(
            spark_min("kafka_offset").alias("min_offset"),
            spark_max("kafka_offset").alias("max_offset"),
        ).orderBy("kafka_topic", "kafka_partition").show(truncate=False)

    spark.stop()

    if failures:
        print("Bronze validation FAILED")
        for failure in failures:
            print(f"- {failure}")
        return 1

    print("Bronze validation PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
