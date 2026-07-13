import argparse

from pyspark.sql import SparkSession


def parse_args():
    parser = argparse.ArgumentParser(description="Inspect Bronze Parquet output.")
    parser.add_argument(
        "--path",
        default="data/bronze/cdc_events",
        help="Bronze Parquet path to inspect.",
    )
    parser.add_argument(
        "--sample-size",
        type=int,
        default=5,
        help="Number of sample rows to show.",
    )
    return parser.parse_args()


def main():
    args = parse_args()
    spark = SparkSession.builder.appName("inspect-bronze-output").getOrCreate()
    spark.sparkContext.setLogLevel("WARN")

    df = spark.read.parquet(args.path)

    print("Columns:")
    print(df.columns)

    print("Counts by source_table:")
    df.groupBy("source_table").count().orderBy("source_table").show(truncate=False)

    print("Counts by source_table and operation:")
    df.groupBy("source_table", "debezium_op").count().orderBy(
        "source_table", "debezium_op"
    ).show(truncate=False)

    duplicate_offsets = (
        df.groupBy("kafka_topic", "kafka_partition", "kafka_offset")
        .count()
        .where("count > 1")
    )

    duplicate_count = duplicate_offsets.count()
    print(f"Duplicate Kafka offsets: {duplicate_count}")
    if duplicate_count:
        duplicate_offsets.orderBy(
            "kafka_topic", "kafka_partition", "kafka_offset"
        ).show(args.sample_size, truncate=False)

    print("Sample rows:")
    df.select(
        "kafka_topic",
        "kafka_offset",
        "debezium_op",
        "source_table",
        "before_json",
        "after_json",
    ).show(args.sample_size, truncate=120)

    spark.stop()


if __name__ == "__main__":
    main()
