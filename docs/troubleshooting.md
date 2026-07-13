# Troubleshooting Guide

# 1. Overview

This document contains common issues, root causes, and fixes encountered during development of the Ecom-ETL project.

Current infrastructure scope:

* PostgreSQL
* Kafka (KRaft)
* Debezium
* Python simulator

---

# 2. Docker Issues

# Problem: Container starts but service is unavailable

## Symptoms

Examples:

```text
curl: (56) Recv failure: Connection reset by peer
```

or:

```text
Connection refused
```

---

## Possible Causes

* Service still starting
* Internal service crash
* Incorrect port mapping
* Dependency service unavailable

---

## Fix

Check container status:

```bash
docker ps
```

Check logs:

```bash
docker logs <container_name>
```

Wait several seconds and retry.

---

# Problem: PostgreSQL data disappears after restart

## Cause

PostgreSQL container has no persistent Docker volume.

---

## Fix

Add persistent volume:

```yml
volumes:
  - postgres_data:/var/lib/postgresql/data
```

---

## Important

Avoid:

```bash
docker compose down -v
```

Reason:

* Deletes PostgreSQL data volume.

---

# 3. Kafka Issues

# Problem: Kafka topics not created

## Symptoms

Kafka only shows internal topics:

```text
__consumer_offsets
my_connect_configs
my_connect_offsets
my_connect_statuses
```

CDC topics missing.

---

## Possible Causes

* Debezium connector not running
* No database activity
* PostgreSQL tables missing
* Connector registration failed

---

## Fix

Verify connector:

```bash
curl http://localhost:8083/connectors
```

Verify connector status:

```bash
curl http://localhost:8083/connectors/postgres-connector/status
```

Generate new PostgreSQL activity:

```bash
python scripts/data_simulator.py <csv_file>
```

---

# Problem: Kafka Connect replication factor error

## Symptoms

Examples:

```text
Replication factor: 3 larger than available brokers: 1
```

---

## Cause

Single-node Kafka setup using default replication factor.

---

## Fix

Set replication factors to 1:

```yml
CONFIG_STORAGE_REPLICATION_FACTOR: 1
OFFSET_STORAGE_REPLICATION_FACTOR: 1
STATUS_STORAGE_REPLICATION_FACTOR: 1
```

---

# Problem: Kafka consumer appears frozen

## Symptoms

Consumer CLI waits indefinitely.

---

## Cause

Kafka consumer continuously listens for new streaming messages.

Behavior similar to:

```text
tail -f
```

---

## Fix

Limit messages:

```bash
--max-messages 3
```

Example:

```bash
docker exec -it cdc_kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 \
  --topic ecom.public.user_events \
  --max-messages 3
```

---

# 4. Debezium Issues

# Problem: Debezium connector returns HTTP 500

## Symptoms

```json
{"error_code":500,"message":null}
```

---

## Possible Causes

* Invalid JSON file
* Wrong payload structure
* Empty config file

---

## Fix

Validate JSON:

```bash
python -m json.tool <file.json>
```

---

# Problem: PUT /config returns deserialize error

## Symptoms

Example:

```text
Cannot deserialize value of type `java.lang.String`
```

---

## Cause

Incorrect payload structure for:

```text
PUT /connectors/{name}/config
```

---

## Explanation

### POST /connectors

Requires:

```json
{
  "name": "postgres-connector",
  "config": {
    ...
  }
}
```

---

### PUT /connectors/{name}/config

Requires ONLY:

```json
{
  ...
}
```

No wrapper object.

---

## Fix

Use separate config-only JSON file.

Example:

```text
postgres-connector-config.json
```

---

# Problem: Debezium connector exists but no tasks running

## Symptoms

```json
"tasks": []
```

---

## Possible Causes

* Kafka unavailable
* PostgreSQL unavailable
* Connector initialization incomplete

---

## Fix

Check:

```bash
docker ps
```

Verify Kafka:

```bash
docker logs cdc_kafka
```

Verify PostgreSQL:

```bash
docker logs cdc_postgres
```

Verify connector status:

```bash
curl http://localhost:8083/connectors/postgres-connector/status
```

Expected:

```json
"state":"RUNNING"
```

---

# Problem: Decimal values appear as encoded strings

## Symptoms

Example:

```text
"price":"AL8L"
```

---

## Cause

Debezium encodes PostgreSQL DECIMAL as binary format.

---

## Fix

Add connector configuration:

```json
"decimal.handling.mode": "string"
```

---

## Result

Readable values:

```text
"price":"146.70"
```

---

# 5. PostgreSQL Issues

# Problem: Debezium CDC does not capture changes

## Possible Causes

* wal_level not logical
* Connector misconfiguration
* Table not included
* No new WAL changes

---

## Fix

Verify PostgreSQL configuration:

```text
wal_level=logical
```

Verify included tables:

```json
"table.include.list"
```

Generate new INSERT/UPDATE activity.

---

# Problem: Schema scripts run repeatedly

## Clarification

PostgreSQL init scripts only run:

```text
ONCE
```

when the PostgreSQL volume is initialized for the first time.

---

## Reason

Docker detects existing PostgreSQL data directory.

---

## Trigger Reinitialization

WARNING:

```bash
docker compose down -v
```

Deletes database volume and forces schema recreation.

---

# 6. Python Simulator Issues

# Problem: Simulator slower after modifications

## Possible Causes

* Excessive logging
* row.get() overhead
* Frequent commits
* Small batch size

---

## Current Optimizations

Implemented:

* Reduced logging
* Larger batch inserts
* Simplified output
* Checkpoint resume

---

# Problem: Checkpoint should not be committed

## Cause

Checkpoint files are runtime state.

---

## Fix

Add to:

```text
.gitignore
```

Example:

```gitignore
checkpoints/
```

---

# 7. Spark Bronze Issues

# Problem: Spark Kafka package cannot be resolved

## Symptoms

Examples:

```text
UNRESOLVED DEPENDENCIES
SSLHandshakeException
spark-sql-kafka-0-10_2.12 not found
```

---

## Cause

Spark needs the Kafka connector jars. Downloading from Maven can fail locally because of SSL or network issues.

---

## Fix

Use the local runner:

```bash
scripts/run_bronze_streaming.sh
```

The runner mounts jars from:

```text
/mnt/c/Users/ddb11/.ivy2/jars
```

---

# Problem: Windows Spark writes to `C:\wsl.localhost`

## Symptoms

Bronze files appear under:

```text
C:\wsl.localhost\...
```

instead of the WSL project directory.

---

## Cause

Windows Spark and Hadoop can interpret WSL UNC paths as local Windows paths.

---

## Fix

Prefer Docker Spark from WSL:

```bash
scripts/run_bronze_streaming.sh
```

---

# Problem: Bronze output has duplicate events

## Possible Causes

* Checkpoint was deleted while output was kept.
* A different checkpoint path was used for the same output path.
* Data was replayed from `earliest` into an existing output path.

---

## Fix

Validate duplicate Kafka offsets:

```bash
scripts/validate_bronze.sh
```

Use one stable checkpoint path for the Bronze output:

```text
checkpoints/spark/bronze_cdc_events
```

If replaying from `earliest`, use a fresh output path and fresh checkpoint path.

---

# Problem: Need to rebuild local Bronze from scratch

## Fix

Use the reset script:

```bash
CONFIRM_RESET_LOCAL_BRONZE=yes scripts/reset_local_bronze.sh
```

Then run a backfill into a fresh local Bronze path:

```bash
TRIGGER=once STARTING_OFFSETS=earliest scripts/run_bronze_streaming.sh
```

Important:

* Do not delete checkpoint while keeping the same output path unless you intend to replay.
* Replaying from `earliest` into an existing output path can create duplicates.

---

# Problem: Spark output files are owned by root

## Cause

The Docker Spark runner writes as root to avoid container internal permission issues.

---

## Fix

The runner fixes ownership automatically on exit. If interrupted externally, run:

```bash
docker run --rm --user 0 \
  -v /home/ddb11/ecom-etl:/opt/ecom-etl \
  bitnamilegacy/spark:3.5.1-debian-12-r9 \
  chown -R 1000:1000 /opt/ecom-etl/checkpoints/spark /opt/ecom-etl/data/bronze
```

---

# 8. Useful Debugging Commands

## Docker Status

```bash
docker ps
```

---

## Debezium Logs

```bash
docker logs cdc_debezium
```

---

## Filter Errors

```bash
docker logs cdc_debezium 2>&1 | grep -Ei "error|exception|failed"
```

---

## Kafka Topics

```bash
docker exec -it cdc_kafka /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server localhost:9092 \
  --list
```

---

## Kafka Consume

```bash
docker exec -it cdc_kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 \
  --topic ecom.public.user_events \
  --max-messages 3
```

---

## Validate JSON

```bash
python -m json.tool <file.json>
```

---

# 9. Current Known Constraints

## Resource Constraints

Current machine:

* 16GB RAM

Potential bottlenecks:

* Spark + Kafka + Debezium simultaneously
* Docker memory allocation

Current mitigation strategy:

* Separate ingest and transform workloads

---

# 10. Planned Future Troubleshooting Additions

Future sections planned:

* BigQuery integration issues
* dbt model issues
* Airflow DAG issues
* GCS authentication issues
