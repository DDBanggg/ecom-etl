# Development Startup Checklist

Use this checklist when starting work on the project from WSL.

## 1. Open The Project

Run in WSL:

```bash
cd /home/ddb11/ecom-etl
```

## 2. Activate Python Virtualenv

```bash
source venv/bin/activate
```

If dependencies changed:

```bash
pip install -r requirements.txt
pip install -r requirements-dev.txt
```

## 3. Start Docker Desktop

Start Docker Desktop on Windows, then verify from WSL:

```bash
docker --version
docker ps
```

Docker is required for Spark Bronze validation and local infrastructure.

## 4. Start Local Ingest Infrastructure When Needed

```bash
docker compose --profile ingest up -d
```

Verify:

```bash
docker ps
curl http://localhost:8083/connectors
```

Expected core containers:

```text
cdc_postgres
cdc_kafka
cdc_debezium
```

## 5. Check GCP Login From WSL

Project:

```bash
gcloud config set project ecom-etl-499516
gcloud config get-value project
```

User credentials:

```bash
gcloud auth list
gcloud auth application-default print-access-token >/dev/null
```

Service account impersonation:

```bash
gcloud auth print-access-token \
  --impersonate-service-account=ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com >/dev/null
```

If ADC is stale, refresh it:

```bash
gcloud auth application-default revoke
gcloud auth application-default login --no-launch-browser
gcloud config set project ecom-etl-499516
```

Do not use JSON keys for this project. Local GCP access uses OAuth plus service account impersonation.

## 6. Verify GCP Resources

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

## 7. Validate Local Bronze

```bash
scripts/validate_bronze.sh
```

Expected current sample:

```text
Total rows: 5
products_inventory: 4
user_events: 1
Bronze validation PASSED
```

## 8. Run Local dbt With DuckDB

```bash
scripts/run_local_dbt.sh
```

Expected result:

```text
dbt run: PASS=11
dbt test: PASS=42
```

## 9. Upload Bronze To GCS

```bash
scripts/upload_bronze_to_gcs.sh
```

Current uploaded sample size:

```text
4 parquet objects
37,303 bytes
36.43 KiB
```

## 10. Recreate BigQuery Bronze External Table

```bash
scripts/create_bigquery_bronze_external_table.sh
```

Expected current counts:

```text
products_inventory: 4
user_events: 1
```

## 11. Run dbt On BigQuery

```bash
scripts/run_bigquery_dbt.sh
```

Expected result:

```text
dbt debug: All checks passed
dbt run: PASS=11
dbt test: PASS=42
```

## 12. Validate BigQuery Warehouse

```bash
scripts/validate_bigquery_warehouse.sh
```

This checks expected Bronze, Silver, and Gold tables, then runs row-count and smoke-metric queries.

## 13. Start Local Airflow When Needed

Run from WSL and use the host UID so Airflow can update local DuckDB and dbt artifacts:

```bash
export AIRFLOW_UID="$(id -u)"
export ECOM_ETL_HOME="/home/ddb11/ecom-etl"
docker compose --profile airflow up airflow-init
docker compose --profile airflow up -d airflow-webserver airflow-scheduler
scripts/sync_gcloud_to_airflow.sh
```

The sync command copies the current WSL gcloud OAuth configuration into the ignored `airflow_gcloud_config` Docker volume. Re-run it after refreshing `gcloud auth` or recreating volumes.

Open:

```text
http://localhost:8080
```

Default local credentials:

```text
airflow / airflow
```

Useful DAGs:

```text
local_bronze_to_dbt
gcp_bronze_to_bigquery_dbt
```

Stop Airflow:

```bash
docker compose --profile airflow down
```

## 14. Cost Safety Notes

The current sample is tiny: 37,303 bytes in GCS and 5 Bronze rows. BigQuery scans are also tiny. Avoid starting always-on GCP services such as Cloud Composer, Compute Engine, or Dataproc until explicitly needed.
