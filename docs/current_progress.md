# Current Progress

# 1. Current Project Status

## Current Sprint

```text
Sprint 4 dashboard completed; Sprint 5 core Airflow orchestration validated
```

## Current Overall Status

Operational pipeline:

```text
CSV -> PostgreSQL -> Debezium -> Kafka -> Spark Bronze -> GCS -> BigQuery Bronze -> dbt Silver/Gold
```

The CDC foundation, local Bronze layer, GCS upload, BigQuery external Bronze table, dbt Silver/Gold warehouse execution, four-page Looker Studio dashboard, and both Airflow E2E DAGs are working.

---

# 2. Environment Status

| Component | Status |
| --- | --- |
| Windows + WSL2 Ubuntu | Completed |
| Python 3.12.3 | Completed |
| Project venv | Completed |
| Docker Desktop / WSL integration | Completed |
| gcloud CLI in WSL | Completed |
| dbt Core + DuckDB + BigQuery adapters | Completed |

Key local paths:

```text
Project: /home/ddb11/ecom-etl
Virtualenv: /home/ddb11/ecom-etl/venv
Simulator checkpoints: checkpoints/simulator/
Spark checkpoints: checkpoints/spark/
Local Bronze: data/bronze/cdc_events
```

---

# 3. Local CDC And Bronze Status

Completed:

* PostgreSQL logical replication setup.
* Kafka KRaft + Debezium Connect setup.
* Debezium connector for `public.user_events` and `public.products_inventory`.
* Python simulator with checkpoint resume.
* Spark Structured Streaming Bronze writer.
* Local Bronze validation script.
* Local Bronze reset script.

Current verified Bronze sample:

```text
Total rows: 5
products_inventory: 4
user_events: 1
Invalid Debezium op rows: 0
Raw JSON parse failures: 0
Duplicate Kafka offsets: 0
Bronze validation PASSED
```

---

# 4. GCP Status

Current resources:

```text
Project: ecom-etl-499516
Location: asia-southeast1
Service account: ecom-etl-dev@ecom-etl-499516.iam.gserviceaccount.com
GCS bucket: gs://ecom-etl-499516-ecom-bronze
BigQuery datasets: bronze, silver, gold
```

Authentication approach:

```text
No JSON key.
WSL user OAuth + service account impersonation.
```

Required impersonation binding is configured:

```text
user:ddb110305@gmail.com
roles/iam.serviceAccountTokenCreator
```

---

# 5. GCS Bronze Status

Completed:

* Uploaded local Bronze parquet to GCS.
* Preserved partition layout by `source_table` and `ingest_date`.

Current uploaded path:

```text
gs://ecom-etl-499516-ecom-bronze/bronze/cdc_events/
```

Current uploaded sample:

```text
4 parquet objects
37,303 bytes
36.43 KiB
```

---

# 6. BigQuery Bronze Status

Completed:

* External table created over GCS Bronze parquet.
* Hive partition columns are available.

Current table:

```text
ecom-etl-499516.bronze.cdc_events
```

Current verified counts:

```text
products_inventory: 4
user_events: 1
```

---

# 7. dbt Silver Status

Completed locally and on BigQuery:

* `stg_bronze_cdc_events`
* `stg_user_events`
* `stg_products_inventory_events`
* `silver_user_events`
* `silver_inventory_changes`
* `silver_products_inventory_current`

Current BigQuery result:

```text
dbt debug: All checks passed
dbt run: PASS=11 WARN=0 ERROR=0 SKIP=0
dbt test: PASS=42 WARN=0 ERROR=0 SKIP=0
```

---

# 8. dbt Gold Status

Completed locally and on BigQuery:

* `gold_daily_events`
* `gold_daily_revenue`
* `gold_product_performance`
* `gold_funnel_daily`
* `gold_inventory_daily`

Gold tables are now available in the BigQuery `gold` dataset.

---

# 9. Looker Studio Status

Completed and visually validated on 2026-07-13:

* Report: [Ecom ETL Analytics Dashboard](https://lookerstudio.google.com/reporting/ec6473ee-433c-4ce8-bdde-26b789ff2ef6)
* Executive Overview uses the daily Gold query for revenue, purchases, users, conversion, and event trend.
* Funnel Analysis shows view, cart, and purchase session stages.
* Product Performance uses the dedicated `gold_product_performance` data source.
* Inventory Monitoring shows change volume, updates, net stock delta, and daily movement.
* Screenshots are stored under `docs/images/looker-dashboard-*.png`.

---

# 10. Airflow Status

Completed and runtime-validated on 2026-07-13:

* Airflow metadata database, webserver, and scheduler run in the Docker profile.
* Local DAG completes Bronze ingest, validation, inspection, and local dbt.
* GCP DAG uploads Bronze to GCS, recreates BigQuery Bronze, runs dbt, and validates the warehouse.
* OAuth is synchronized into a Docker named volume; tasks use service-account impersonation without a JSON key.
* Local run `manual_e2e_20260713_v3`: success (4/4 tasks).
* GCP run `manual_e2e_20260713_v2`: success (5/5 tasks).
* Portfolio screenshots are stored at `docs/images/airflow-local-e2e.png` and
  `docs/images/airflow-gcp-e2e.png`.
* Environment-gated production schedules use `Asia/Ho_Chi_Minh` and remain safely disabled by default.
* Both DAGs limit concurrency to one active run and enforce a four-hour timeout.
* Optional failure email alerts are wired through `AIRFLOW_ALERT_EMAIL` and Airflow SMTP variables.
* `scripts/monitor_airflow.sh` validates scheduler/database health and latest-run freshness.
* BigQuery dbt and validation queries have a 1 GiB default maximum-bytes-billed cap.
* `scripts/configure_gcp_guardrails.sh` previews 30-day GCS and BigQuery Bronze retention policies.

Remaining production activation:

* Enable schedules after agreeing the production run windows.
* Configure SMTP and run the monitor from an external scheduler.
* Explicitly apply the reviewed GCP retention plan.

---

# 11. Documentation Status

Current important docs:

```text
docs/setup.md
docs/development_startup.md
docs/gcp_bigquery_runbook.md
docs/sprint3_silver.md
docs/sprint4_gold_dashboard.md
docs/sprint5_airflow.md
docs/troubleshooting.md
```

---

# 12. Next Recommended Steps

1. Review the proposed schedules, then set `AIRFLOW_ENABLE_SCHEDULES=true`.
2. Configure SMTP/failure recipients and schedule `scripts/monitor_airflow.sh` externally.
3. Review and explicitly apply the 30-day GCP retention plan.
4. Group the current workspace changes into reviewable Git commits.
