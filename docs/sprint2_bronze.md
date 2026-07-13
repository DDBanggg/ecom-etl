# Sprint 2 Bronze Streaming

# 1. Objective

Build the first Bronze layer ingestion path:

```text
Kafka CDC topics -> Spark Structured Streaming -> Bronze Parquet
```

Current Bronze job:

```text
spark_jobs/bronze_streaming.py
```

Inspection utility:

```text
spark_jobs/inspect_bronze.py
```

Validation utility:

```text
spark_jobs/validate_bronze.py
```

---

# 2. Current Input Topics

```text
ecom.public.user_events
ecom.public.products_inventory
```

Both topics use Debezium JSON envelope format with fields such as:

* before
* after
* op
* source
* ts_ms

---

# 3. Bronze Output Shape

The Bronze job intentionally keeps the CDC payload mostly raw.

Important columns:

* kafka_topic
* kafka_partition
* kafka_offset
* kafka_timestamp
* kafka_key
* raw_value
* debezium_op
* debezium_ts_ms
* source_db
* source_schema
* source_table
* source_lsn
* source_tx_id
* before_json
* after_json
* bronze_ingested_at
* ingest_date
* ingest_hour

Partitioning:

```text
source_table
ingest_date
```

Reason:

* Bronze should preserve raw CDC history.
* user_events and products_inventory have different schemas.
* Older Kafka messages may still contain pre-fix decimal encodings, so Silver should handle normalization later.

---

# 4. Docker Spark Run Command

Recommended runner for this local project:

```bash
scripts/run_bronze_streaming.sh
```

Default paths:

```text
Output:     data/bronze/cdc_events
Checkpoint: checkpoints/spark/bronze_cdc_events
```

The runner uses Docker Spark, joins the Kafka Docker network, mounts the project, mounts local Spark Kafka connector jars, and fixes output ownership after the run.

Useful overrides:

```bash
TRIGGER=once STARTING_OFFSETS=earliest scripts/run_bronze_streaming.sh
```

```bash
TRIGGER=processingTime STARTING_OFFSETS=latest scripts/run_bronze_streaming.sh
```

Continuous short test with timeout:

```bash
timeout 95s env TRIGGER=processingTime STARTING_OFFSETS=latest scripts/run_bronze_streaming.sh
```

Stop continuous mode:

* Press `Ctrl+C` in the running terminal.
* Use `timeout` during local testing.

Runner options:

```text
TOPICS
QUERY_NAME
TRIGGER
STARTING_OFFSETS
PROCESSING_TIME
MAX_OFFSETS_PER_TRIGGER
OUTPUT_PATH
CHECKPOINT_PATH
```

---

# 5. Inspect Bronze Output

```bash
scripts/inspect_bronze.sh
```

Validate Bronze output:

```bash
scripts/validate_bronze.sh
```

Validation checks:

* Bronze path is readable
* Dataset is not empty
* Required columns exist
* Required columns are not null
* Debezium operation is one of `c`, `u`, `d`, `r`
* `source_table` is expected
* Kafka offsets are not duplicated

Reset local Bronze output and checkpoint:

```bash
CONFIRM_RESET_LOCAL_BRONZE=yes scripts/reset_local_bronze.sh
```

This only removes:

```text
data/bronze/
checkpoints/spark/bronze_cdc_events
```

It does not remove Kafka, PostgreSQL, Debezium, or simulator checkpoints.

Current verified output:

```text
products_inventory: 67838 rows
user_events: 730000 rows
```

Current main Bronze verification:

```text
Output: data/bronze/cdc_events
Checkpoint: checkpoints/spark/bronze_cdc_events
Verified date: 2026-05-21
```

Verified CDC rows consumed from the active checkpoint:

```text
products_inventory: 2 rows
user_events: 1 row
```

Verified operations:

* user_events insert (`op = c`)
* products_inventory insert (`op = c`)
* products_inventory update (`op = u`)

Continuous mode verification:

```text
Verified date: 2026-05-21
Trigger: processingTime
Additional products_inventory update consumed at Kafka offset 67840
Current main Bronze count:
  products_inventory: 3 rows
  user_events: 1 row
```

Checkpoint recovery verification:

```text
Verified date: 2026-05-21
Checkpoint: checkpoints/spark/bronze_cdc_events
Recovery event: products_inventory update at Kafka offset 67841
No-op rerun: no additional rows written
Duplicate Kafka offsets: 0
Current main Bronze count:
  products_inventory: 4 rows
  user_events: 1 row
```

Local quality validation:

```text
Verified date: 2026-05-21
Command: scripts/validate_bronze.sh
Result: PASSED
Duplicate Kafka offsets: 0
```

Enhanced validation now also reports:

* raw JSON parse failures
* Debezium op mismatches between parsed JSON and Bronze column
* count by `ingest_date`
* min/max Kafka offsets by topic and partition

---

# 6. Notes

## Windows Spark Path Issue

Running Windows `spark-submit` against WSL UNC paths can write to an unintended local Windows path such as:

```text
C:\wsl.localhost\...
```

For this project, prefer Docker Spark or native WSL Spark.

## Maven Package Issue

Resolving:

```text
org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.5
```

failed locally because Maven access hit SSL handshake errors. The current workaround uses Kafka connector jars already available in:

```text
/mnt/c/Users/ddb11/.ivy2/jars
```

## Trigger.Once Behavior

Spark 3.5 may ignore `maxOffsetsPerTrigger` with `Trigger.Once`.

Use `starting-offsets latest` for a clean incremental test, or use a fresh checkpoint/output path when intentionally replaying from `earliest`.
