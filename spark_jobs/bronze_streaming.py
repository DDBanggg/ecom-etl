import argparse

from pyspark.sql import SparkSession
from pyspark.sql.functions import (
    col,
    current_timestamp,
    date_format,
    get_json_object,
    to_date,
)


DEFAULT_TOPICS = "ecom.public.user_events,ecom.public.products_inventory"


def parse_args():
    parser = argparse.ArgumentParser(
        description="Stream Debezium CDC events from Kafka into the Bronze layer."
    )
    parser.add_argument(
        "--bootstrap-servers",
        default="localhost:29092",
        help="Kafka bootstrap servers. Use localhost:29092 from host Spark, kafka:9092 from Docker network.",
    )
    parser.add_argument(
        "--topics",
        default=DEFAULT_TOPICS,
        help="Comma-separated Kafka topic list to consume.",
    )
    parser.add_argument(
        "--starting-offsets",
        default="latest",
        choices=["earliest", "latest"],
        help="Kafka starting offsets for a new checkpoint.",
    )
    parser.add_argument(
        "--output-path",
        default="data/bronze/cdc_events",
        help="Bronze Parquet output path.",
    )
    parser.add_argument(
        "--checkpoint-path",
        default="checkpoints/spark/bronze_cdc_events",
        help="Spark Structured Streaming checkpoint path.",
    )
    parser.add_argument(
        "--trigger",
        default="processingTime",
        choices=["processingTime", "availableNow", "once"],
        help="Use processingTime for continuous streaming, availableNow for backfill, once for a one-off run.",
    )
    parser.add_argument(
        "--processing-time",
        default="30 seconds",
        help="Processing-time trigger interval when --trigger=processingTime.",
    )
    parser.add_argument(
        "--max-offsets-per-trigger",
        type=int,
        default=None,
        help="Optional cap for Kafka records processed per micro-batch.",
    )
    parser.add_argument(
        "--query-name",
        default="bronze_cdc_events",
        help="Spark Structured Streaming query name.",
    )
    return parser.parse_args()


def build_spark_session():
    return (
        SparkSession.builder.appName("ecom-bronze-cdc-streaming")
        .config("spark.sql.session.timeZone", "UTC")
        .config("spark.sql.shuffle.partitions", "2")
        .getOrCreate()
    )


def read_kafka_stream(spark, args):
    reader = (
        spark.readStream.format("kafka")
        .option("kafka.bootstrap.servers", args.bootstrap_servers)
        .option("subscribe", args.topics)
        .option("startingOffsets", args.starting_offsets)
        .option("failOnDataLoss", "false")
    )

    if args.max_offsets_per_trigger:
        reader = reader.option("maxOffsetsPerTrigger", args.max_offsets_per_trigger)

    return reader.load()


def transform_to_bronze(kafka_df):
    value_json = col("value").cast("string")

    return (
        kafka_df.select(
            col("topic").alias("kafka_topic"),
            col("partition").alias("kafka_partition"),
            col("offset").alias("kafka_offset"),
            col("timestamp").alias("kafka_timestamp"),
            col("timestampType").alias("kafka_timestamp_type"),
            col("key").cast("string").alias("kafka_key"),
            value_json.alias("raw_value"),
        )
        .withColumn("debezium_op", get_json_object(col("raw_value"), "$.op"))
        .withColumn("debezium_ts_ms", get_json_object(col("raw_value"), "$.ts_ms").cast("long"))
        .withColumn("source_connector", get_json_object(col("raw_value"), "$.source.connector"))
        .withColumn("source_name", get_json_object(col("raw_value"), "$.source.name"))
        .withColumn("source_db", get_json_object(col("raw_value"), "$.source.db"))
        .withColumn("source_schema", get_json_object(col("raw_value"), "$.source.schema"))
        .withColumn("source_table", get_json_object(col("raw_value"), "$.source.table"))
        .withColumn("source_lsn", get_json_object(col("raw_value"), "$.source.lsn").cast("long"))
        .withColumn("source_tx_id", get_json_object(col("raw_value"), "$.source.txId").cast("long"))
        .withColumn("source_snapshot", get_json_object(col("raw_value"), "$.source.snapshot"))
        .withColumn("before_json", get_json_object(col("raw_value"), "$.before"))
        .withColumn("after_json", get_json_object(col("raw_value"), "$.after"))
        .withColumn("bronze_ingested_at", current_timestamp())
        .withColumn("ingest_date", to_date(col("bronze_ingested_at")))
        .withColumn("ingest_hour", date_format(col("bronze_ingested_at"), "HH"))
    )


def write_bronze_stream(bronze_df, args):
    writer = (
        bronze_df.writeStream.format("parquet")
        .option("path", args.output_path)
        .option("checkpointLocation", args.checkpoint_path)
        .outputMode("append")
        .queryName(args.query_name)
        .partitionBy("source_table", "ingest_date")
    )

    if args.trigger == "availableNow":
        writer = writer.trigger(availableNow=True)
    elif args.trigger == "once":
        writer = writer.trigger(once=True)
    else:
        writer = writer.trigger(processingTime=args.processing_time)

    return writer.start()


def main():
    args = parse_args()
    spark = build_spark_session()
    spark.sparkContext.setLogLevel("WARN")

    print("Bronze streaming config")
    print(f"  query_name: {args.query_name}")
    print(f"  bootstrap_servers: {args.bootstrap_servers}")
    print(f"  topics: {args.topics}")
    print(f"  starting_offsets: {args.starting_offsets}")
    print(f"  trigger: {args.trigger}")
    print(f"  processing_time: {args.processing_time}")
    print(f"  max_offsets_per_trigger: {args.max_offsets_per_trigger}")
    print(f"  output_path: {args.output_path}")
    print(f"  checkpoint_path: {args.checkpoint_path}")

    kafka_df = read_kafka_stream(spark, args)
    bronze_df = transform_to_bronze(kafka_df)
    query = write_bronze_stream(bronze_df, args)
    query.awaitTermination()


if __name__ == "__main__":
    main()
