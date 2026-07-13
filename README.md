# Ecom ETL

End-to-end data engineering pipeline that turns e-commerce events into analytics-ready BigQuery tables using CDC, streaming, medallion modeling, and Airflow orchestration.

## Architecture

```text
CSV simulator
  -> PostgreSQL
  -> Debezium CDC
  -> Kafka
  -> Spark Structured Streaming
  -> Parquet Bronze
  -> Google Cloud Storage
  -> BigQuery external Bronze
  -> dbt Silver and Gold
  -> Looker Studio dashboard
```

Airflow provides two independently runnable workflows:

```text
local_bronze_to_dbt
  Bronze ingest -> validation -> inspection -> local dbt run/test

gcp_bronze_to_bigquery_dbt
  GCS upload -> BigQuery Bronze -> Bronze validation -> dbt -> warehouse validation
```

## Technology

| Layer | Technology |
| --- | --- |
| Source and OLTP | Python, PostgreSQL 15 |
| CDC and transport | Debezium 2.4, Kafka 3.9 KRaft |
| Stream processing | Spark Structured Streaming 3.5 |
| Lake storage | Parquet, Google Cloud Storage |
| Warehouse | BigQuery |
| Transformation and quality | dbt Core, dbt-bigquery, dbt-duckdb |
| Orchestration | Apache Airflow 2.10, Docker Compose |
| Visualization | Looker Studio |

## Current Status

Validated on 2026-07-13:

| Check | Result |
| --- | --- |
| Debezium connector and task | Running |
| Bronze validation | 5 rows, 0 invalid operations, 0 JSON failures, 0 duplicate offsets |
| Local dbt | 11/11 models, 42/42 tests |
| BigQuery dbt | 11/11 models, 42/42 tests |
| Local Airflow E2E | `manual_e2e_20260713_v3`: success |
| GCP Airflow E2E | `manual_e2e_20260713_v2`: success |
| GCP authentication | User OAuth plus service-account impersonation; no JSON key |
| Looker Studio | Four-page report connected to BigQuery Gold tables |

The sample contains four `products_inventory` CDC rows and one `user_events` row. Gold smoke metrics report gross revenue `123.45` and one purchase event/session.

## Warehouse Models

Silver models clean, type, and deduplicate the Debezium event stream:

```text
silver_user_events
silver_inventory_changes
silver_products_inventory_current
```

Gold models expose dashboard-ready metrics:

```text
gold_daily_events
gold_daily_revenue
gold_funnel_daily
gold_inventory_daily
gold_product_performance
```

## Quick Start

Create `.env` from `.env.example`, then start the CDC stack:

```bash
docker compose --profile ingest up -d
curl http://localhost:8083/connectors
```

Run and validate Bronze manually from WSL:

```bash
TRIGGER=availableNow STARTING_OFFSETS=latest scripts/run_bronze_streaming.sh
scripts/validate_bronze.sh
scripts/run_local_dbt.sh
```

Start Airflow:

```bash
export AIRFLOW_UID="$(id -u)"
docker compose --profile airflow build
docker compose --profile airflow up airflow-init
docker compose --profile airflow up -d airflow-webserver airflow-scheduler
scripts/sync_gcloud_to_airflow.sh
```

Open Airflow at [http://localhost:8080](http://localhost:8080) with local credentials `airflow / airflow`, then trigger either DAG.

## GCP Resources

```text
Project: ecom-etl-499516
Location: asia-southeast1
Bucket: gs://ecom-etl-499516-ecom-bronze
Datasets: bronze, silver, gold
Service account: ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com
```

The project uses local user OAuth and service-account impersonation. Credentials are synchronized into an ignored Docker named volume and are never copied into the image or committed to Git.

## Documentation

- [Architecture](docs/architecture.md)
- [Setup](docs/setup.md)
- [Development startup](docs/development_startup.md)
- [GCP and BigQuery runbook](docs/gcp_bigquery_runbook.md)
- [Airflow orchestration](docs/sprint5_airflow.md)
- [Gold models and Looker Studio dashboard](docs/sprint4_gold_dashboard.md)
- [Current progress](docs/current_progress.md)
- [Troubleshooting](docs/troubleshooting.md)

## Production Activation

Operational controls are implemented with safe defaults:

- DAG schedules are configured for `Asia/Ho_Chi_Minh` but remain disabled until `AIRFLOW_ENABLE_SCHEDULES=true`.
- `scripts/monitor_airflow.sh` checks Airflow health and the freshness of both DAGs.
- BigQuery validation and dbt jobs are capped at `BQ_MAXIMUM_BYTES_BILLED` (1 GiB by default).
- `scripts/configure_gcp_guardrails.sh` previews 30-day GCS and BigQuery Bronze retention policies.

Production activation still requires SMTP details for failure emails and an explicit
`APPLY_GCP_GUARDRAILS=true` run after reviewing the retention plan.
