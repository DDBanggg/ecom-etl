# Setup Documentation

# 1. Project Overview

This document contains setup instructions for the Ecom-ETL project.

Current implemented environment:

* PostgreSQL
* Kafka (KRaft)
* Debezium
* Python simulator

Current operational pipeline:

```text
CSV → PostgreSQL → Debezium → Kafka
```

---

# 2. Environment Requirements

## Operating System

Recommended:

```text
Windows + WSL2 Ubuntu 24.04
```

Alternative:

* Linux
* macOS

---

## Required Software

### Python

Required version:

```text
Python 3.12+
```

---

### Docker

Required:

* Docker Desktop
* Docker Compose

Recommended Docker resources:

* RAM: 12–14 GB

Reason:

* Kafka + Debezium + Spark can consume significant memory.

---

# 3. Clone Repository

```bash
git clone <repository-url>
cd ecom-etl
```

---

# 4. Python Environment Setup

## Create Virtual Environment

```bash
python3 -m venv venv
```

---

## Activate Virtual Environment

### Linux / WSL

```bash
source venv/bin/activate
```

### Windows PowerShell

```powershell
venv\Scripts\Activate.ps1
```

---

## Install Dependencies

```bash
pip install -r requirements.txt
```

---

## Install Local dbt Dependencies

For Sprint 3+ local-prep, install dbt into the existing project virtualenv:

```bash
pip install -r requirements-dev.txt
```

The local dbt profile uses DuckDB and is stored in:

```text
dbt_project/profiles.yml
```

This file is ignored by git. Use this tracked template when recreating it:

```text
dbt_project/profiles.yml.example
```

Validate the dbt project without GCP:

```bash
cd dbt_project
../venv/bin/dbt parse --profiles-dir .
../venv/bin/dbt ls --profiles-dir . --resource-type model
```

Run the full local dbt flow against Bronze Parquet using DuckDB:

```bash
scripts/run_local_dbt.sh
```

This command prepares a local DuckDB view over:

```text
data/bronze/cdc_events/**/*.parquet
```

Then it runs:

```text
dbt run
dbt test
```

---

# 5. Environment Variables

## Create .env

Copy:

```bash
cp .env.example .env
```

---

## Current Required Variables

```env
POSTGRES_HOST=localhost
POSTGRES_PORT=5433
POSTGRES_USER=admin
POSTGRES_PASSWORD=admin
POSTGRES_DB=olist_db
```

---

# 6. Docker Setup

## Current Docker Services

Implemented services:

* PostgreSQL
* Kafka
* Debezium Connect

Docker profile:

```text
ingest
```

---

## Start Infrastructure

```bash
docker compose --profile ingest up -d
```

---

## Verify Containers

```bash
docker ps
```

Expected containers:

* cdc_postgres
* cdc_kafka
* cdc_debezium

---

# 7. PostgreSQL Setup

## Important Configuration

Logical replication enabled:

```text
wal_level=logical
```

Purpose:

* Required for Debezium CDC.

---

## Persistent Volume

Implemented:

```text
postgres_data
```

Purpose:

* Prevent database data loss after container restart.

---

## Automatic Schema Initialization

Current directory:

```text
database/init_scripts/
```

Purpose:

* Automatically create tables during first database initialization.

Important:

* Init scripts only run when PostgreSQL volume is initialized for the first time.

---

# 8. Kafka Setup

## Kafka Mode

Current mode:

```text
KRaft
```

Reason:

* Modern Kafka architecture
* No ZooKeeper dependency
* Simpler setup

---

## Kafka Port Mapping

| Purpose                       | Port  |
| ----------------------------- | ----- |
| Internal Docker communication | 9092  |
| Host access                   | 29092 |

---

# 9. Debezium Setup

## Verify Debezium REST API

```bash
curl http://localhost:8083/
```

Expected result:

* JSON response containing version information.

---

# 10. Register Debezium Connector

## Connector Directory

```text
connectors/debezium_connector/
```

Files:

* postgres-connector.json
* postgres-connector-config.json

---

## Create Connector

```bash
curl -X POST http://localhost:8083/connectors \
  -H "Content-Type: application/json" \
  --data @connectors/debezium_connector/postgres-connector.json
```

---

## Verify Connector

```bash
curl http://localhost:8083/connectors
```

Expected result:

```json
["postgres-connector"]
```

---

## Verify Connector Status

```bash
curl http://localhost:8083/connectors/postgres-connector/status
```

Expected status:

```text
RUNNING
```

---

# 11. Kafka Topic Verification

## List Kafka Topics

```bash
docker exec -it cdc_kafka /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server localhost:9092 \
  --list
```

Expected CDC topics:

```text
ecom.public.user_events
ecom.public.products_inventory
```

---

# 12. Python Simulator Usage

## Simulator File

```text
scripts/data_simulator.py
```

---

## Run Simulator

Example:

```bash
python scripts/data_simulator.py data/2019-Oct.csv
```

Purpose:

* Read CSV data
* Insert events into PostgreSQL
* Generate CDC events

---

## Current Simulator Features

Implemented:

* Batch processing
* Checkpoint resume
* Inventory initialization
* Inventory updates
* CSV file selection

---

# 13. Verify CDC Events

## Consume Kafka Messages

Example:

```bash
docker exec -it cdc_kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 \
  --topic ecom.public.user_events \
  --max-messages 3
```

Expected output:

* Debezium CDC JSON messages.

---

## Verify INSERT Events

Expected field:

```json
"op":"c"
```

Meaning:

* Create / Insert operation.

---

## Verify UPDATE Events

Expected field:

```json
"op":"u"
```

Meaning:

* Update operation.

---

# 14. Decimal Handling Configuration

## Problem

Without configuration:

* PostgreSQL DECIMAL values may appear as encoded binary strings.

Example:

```text
"price":"AL8L"
```

---

## Current Fix

Connector configuration:

```text
"decimal.handling.mode": "string"
```

---

## Result

Readable decimal values:

```text
"price":"146.70"
```

---

# 15. Spark Bronze Local Setup

## Current Bronze Scope

Implemented locally:

```text
Kafka -> Spark Structured Streaming -> Local Bronze Parquet
```

Current output path:

```text
data/bronze/cdc_events
```

Current checkpoint path:

```text
checkpoints/spark/bronze_cdc_events
```

---

## Spark Runtime

Current local runner uses Docker Spark:

```text
bitnamilegacy/spark:3.5.1-debian-12-r9
```

Kafka connector jars are expected at:

```text
/mnt/c/Users/ddb11/.ivy2/jars
```

---

## Run Bronze Streaming

Default continuous mode:

```bash
scripts/run_bronze_streaming.sh
```

One-off local test using the active checkpoint:

```bash
TRIGGER=once STARTING_OFFSETS=latest scripts/run_bronze_streaming.sh
```

Short continuous test:

```bash
timeout 95s env TRIGGER=processingTime STARTING_OFFSETS=latest scripts/run_bronze_streaming.sh
```

---

## Inspect Bronze

```bash
scripts/inspect_bronze.sh
```

---

## Validate Bronze

```bash
scripts/validate_bronze.sh
```

Validation checks:

* Required columns exist
* Required columns are not null
* Debezium operations are valid
* Source tables are expected
* Kafka offsets are not duplicated

---

## Reset Local Bronze

Use only when you intentionally want to rebuild local Bronze output from a fresh Spark checkpoint.

```bash
CONFIRM_RESET_LOCAL_BRONZE=yes scripts/reset_local_bronze.sh
```

This removes:

```text
data/bronze/
checkpoints/spark/bronze_cdc_events
```

---


---

# 16. GCP Keyless Setup From WSL

This project does not use service account JSON keys. Local GCP access uses user OAuth plus service account impersonation.

## Current GCP Resources

```text
Project: ecom-etl-499516
Location: asia-southeast1
Service account: ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com
GCS bucket: gs://ecom-etl-499516-ecom-bronze
BigQuery datasets: bronze, silver, gold
```

## Login From WSL

```bash
gcloud auth login --no-launch-browser
gcloud auth application-default login --no-launch-browser
gcloud config set project ecom-etl-499516
```

Verify user ADC:

```bash
gcloud auth application-default print-access-token >/dev/null
```

Verify service account impersonation:

```bash
gcloud auth print-access-token \
  --impersonate-service-account=ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com >/dev/null
```

If dbt cannot impersonate the service account, refresh ADC:

```bash
gcloud auth application-default revoke
gcloud auth application-default login --no-launch-browser
gcloud config set project ecom-etl-499516
```

## Verify GCP Resources

```bash
gcloud storage buckets list --project=ecom-etl-499516
bq ls --project_id=ecom-etl-499516
```

Expected resources:

```text
gs://ecom-etl-499516-ecom-bronze
bronze
silver
gold
```

## Upload Bronze To GCS

```bash
scripts/upload_bronze_to_gcs.sh
```

Current verified upload:

```text
4 parquet objects
37,303 bytes
```

## Create BigQuery Bronze External Table

```bash
scripts/create_bigquery_bronze_external_table.sh
```

Current external table:

```text
ecom-etl-499516.bronze.cdc_events
```

## Run dbt On BigQuery

```bash
scripts/run_bigquery_dbt.sh
```

Current verified result:

```text
dbt debug: All checks passed
dbt run: PASS=11
dbt test: PASS=42
```

## Airflow Operational Controls

Schedules are disabled by default. Review `.env`, then enable both DAG schedules with:

```env
AIRFLOW_ENABLE_SCHEDULES=true
AIRFLOW_DAG_TIMEZONE=Asia/Ho_Chi_Minh
LOCAL_DAG_SCHEDULE=0 1 * * *
GCP_DAG_SCHEDULE=30 1 * * *
```

Restart the scheduler and webserver after changing these values:

```bash
docker compose --profile airflow up -d airflow-webserver airflow-scheduler
```

Check Airflow health and the latest successful run for each DAG:

```bash
scripts/monitor_airflow.sh
```

Preview the GCS and BigQuery Bronze retention plan:

```bash
scripts/configure_gcp_guardrails.sh
```

Apply it only after confirming that 30-day retention is appropriate:

```bash
APPLY_GCP_GUARDRAILS=true scripts/configure_gcp_guardrails.sh
```

# 17. Useful Commands

## Start Infrastructure

```bash
docker compose --profile ingest up -d
```

---

## Stop Infrastructure

```bash
docker compose --profile ingest down
```

---

## Remove Infrastructure + Volumes

WARNING:

* Deletes PostgreSQL data.

```bash
docker compose --profile ingest down -v
```

---

## View Debezium Logs

```bash
docker logs cdc_debezium
```

---

## Filter Debezium Errors

```bash
docker logs cdc_debezium 2>&1 | grep -Ei "error|exception|failed"
```

---

# 18. Current Known Constraints

## Resource Constraints

Machine:

* 16GB RAM

Potential issue:

* Running Spark + Kafka + Debezium simultaneously.

Current strategy:

* Separate ingest and transform workloads.

---

# 19. Current Orchestration Setup

Implemented infrastructure:

* Google Cloud Storage
* BigQuery
* dbt
* Airflow

Original target pipeline:

This target is implemented through local Bronze, GCS, BigQuery Bronze, dbt Silver/Gold, and a four-page Looker Studio dashboard. Both Airflow DAGs completed end-to-end validation on 2026-07-13. Production controls are implemented with safe defaults; schedule enablement, SMTP credentials, external monitor scheduling, and explicit retention-policy application remain environment-specific activation steps.

```text
Kafka → Spark Streaming → Bronze Layer
```
