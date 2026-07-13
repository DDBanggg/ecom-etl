# GCP BigQuery Runbook

This document records the current keyless GCP workflow for the Ecom ETL project.

## Current GCP Resources

```text
Project: ecom-etl-499516
Location: asia-southeast1
Service account: ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com
GCS bucket: gs://ecom-etl-499516-ecom-bronze
BigQuery datasets: bronze, silver, gold
```

The project does not use local JSON keys. Authentication uses local user OAuth plus service account impersonation.

## Required IAM

The user account needs this binding on the service account:

```text
user:ddb110305@gmail.com
roles/iam.serviceAccountTokenCreator
```

The service account currently has:

```text
roles/storage.admin
roles/bigquery.admin
```

## WSL Login Flow

Run in WSL:

```bash
gcloud auth login --no-launch-browser
gcloud auth application-default login --no-launch-browser
gcloud config set project ecom-etl-499516
```

Verify ADC:

```bash
gcloud auth application-default print-access-token >/dev/null
```

Verify service account impersonation:

```bash
gcloud auth print-access-token \
  --impersonate-service-account=ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com >/dev/null
```

## Airflow Keyless Authentication

Airflow reads gcloud OAuth state from the `airflow_gcloud_config` Docker named volume. After starting Airflow, or after refreshing local OAuth, synchronize it from WSL:

```bash
scripts/sync_gcloud_to_airflow.sh
```

The GCS, BigQuery CLI, and dbt tasks then impersonate `ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com`. No credential file is copied into the image or committed to Git.

If dbt cannot impersonate the service account, refresh ADC:

```bash
gcloud auth application-default revoke
gcloud auth application-default login --no-launch-browser
gcloud config set project ecom-etl-499516
```

## Bronze Upload

Upload local Bronze parquet files:

```bash
scripts/upload_bronze_to_gcs.sh
```

Current verified upload:

```text
gs://ecom-etl-499516-ecom-bronze/bronze/cdc_events/
4 parquet objects
37,303 bytes
```

## Bronze External Table

Create or recreate the external table:

```bash
scripts/create_bigquery_bronze_external_table.sh
```

Current table:

```text
ecom-etl-499516.bronze.cdc_events
```

Current verified counts:

```text
products_inventory: 4
user_events: 1
```

## dbt BigQuery

The local ignored profile `dbt_project/profiles.yml` contains a `bigquery` target based on `profiles.yml.example`.

Run:

```bash
scripts/run_bigquery_dbt.sh
```

Current verified result:

```text
dbt debug: All checks passed
dbt run: PASS=11 WARN=0 ERROR=0 SKIP=0
dbt test: PASS=42 WARN=0 ERROR=0 SKIP=0
```

Created objects:

```text
silver.stg_bronze_cdc_events
silver.stg_products_inventory_events
silver.stg_user_events
silver.silver_inventory_changes
silver.silver_products_inventory_current
silver.silver_user_events
gold.gold_daily_events
gold.gold_daily_revenue
gold.gold_funnel_daily
gold.gold_inventory_daily
gold.gold_product_performance
```
