# Sprint 5 Airflow Local Prep

# 1. Objective

Run and validate local and GCP orchestration for the complete pipeline.

Validated flow:

```text
Airflow DAG -> Bronze Spark ingestion -> Bronze validation -> dbt Silver/Gold -> Data quality
```

---

# 2. Current DAG

Local-prep DAG:

```text
dags/local_bronze_to_dbt_dag.py
```

Tasks:

```text
bronze_ingest_once
validate_bronze
inspect_bronze
dbt_run_and_test_local
```

Task order:

```text
bronze_ingest_once -> validate_bronze -> inspect_bronze -> dbt_run_and_test_local
```

GCP/dbt DAG:

```text
dags/gcp_bronze_to_bigquery_dbt_dag.py
```

Tasks:

```text
upload_bronze_to_gcs
create_bigquery_bronze_external_table
validate_bigquery_before_dbt
run_bigquery_dbt
validate_bigquery_after_dbt
```

Task order:

```text
upload_bronze_to_gcs -> create_bigquery_bronze_external_table -> validate_bigquery_before_dbt -> run_bigquery_dbt -> validate_bigquery_after_dbt
```

---

# 3. Runtime Assumptions

The DAGs use:

```text
ECOM_ETL_HOME=/opt/ecom-etl
```

Override this environment variable if the repo is mounted elsewhere:

```text
ECOM_ETL_HOME=/home/ddb11/ecom-etl
```

The local DAG calls:

```bash
scripts/run_bronze_streaming.sh
scripts/validate_bronze.sh
scripts/inspect_bronze.sh
scripts/run_local_dbt.sh
```

The GCP/dbt DAG currently calls:

```bash
scripts/upload_bronze_to_gcs.sh
scripts/create_bigquery_bronze_external_table.sh
scripts/validate_bigquery_warehouse.sh
scripts/run_bigquery_dbt.sh
```

Spark ingestion and validation run directly in the Airflow image. Docker mode remains available for manual WSL runs. The dbt task runs the same local command used outside Airflow:

```bash
scripts/run_local_dbt.sh
```

This prepares the DuckDB Bronze source, runs dbt models, and executes dbt tests.

---

# 4. Runtime Validation

Completed:

* DAG skeleton
* Task naming
* Retry policy
* Bronze validation task
* Local dbt run/test task
* DAG Python compile validation
* Airflow Docker profile
* Airflow metadata database setup
* Java 17, PySpark 3.5.1, and Kafka connector JARs in the Airflow image
* GCP OAuth config synchronized to a Docker named volume
* Service-account impersonation inside Airflow
* GCS Bronze upload task
* BigQuery external table task
* BigQuery dbt run/test task
* BigQuery warehouse smoke validation task
* Local DAG run `manual_e2e_20260713_v3`: success
* GCP DAG run `manual_e2e_20260713_v2`: success

Portfolio evidence:

![Local Airflow E2E success](images/airflow-local-e2e.png)

![GCP Airflow E2E success](images/airflow-gcp-e2e.png)

Before GCP tasks after a fresh login or volume reset:

```bash
scripts/sync_gcloud_to_airflow.sh
```

Operational controls implemented:

* Schedules are environment-controlled and disabled by default.
* Local DAG default schedule: `0 1 * * *` in `Asia/Ho_Chi_Minh`.
* GCP DAG default schedule: `30 1 * * *` in `Asia/Ho_Chi_Minh`.
* Both DAGs use `max_active_runs=1` and a four-hour run timeout.
* Failure email callbacks are enabled when `AIRFLOW_ALERT_EMAIL` and SMTP variables are set.
* `scripts/monitor_airflow.sh` checks the web health endpoint and latest successful run age.

Enable schedules after reviewing `.env`:

```bash
AIRFLOW_ENABLE_SCHEDULES=true docker compose --profile airflow up -d \
  airflow-webserver airflow-scheduler
```

Run the external health/freshness check:

```bash
scripts/monitor_airflow.sh
```

Remaining production activation:

* Configure SMTP credentials and `AIRFLOW_ALERT_EMAIL` for failure notifications.
* Run the monitor from cron or another external scheduler.

---

# 5. Future DAG Expansion

Planned future DAGs/tasks:

```text
bronze_streaming_dag
dbt_silver_gold_dag
data_quality_dag
```

Possible future task groups:

* check_infrastructure
* run_bronze_stream
* validate_bronze
* run_dbt_silver
* run_dbt_gold
* run_dbt_tests
* publish_metrics
