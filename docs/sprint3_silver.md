# Sprint 3 Silver Local Prep

# 1. Objective

Implement and verify the BigQuery + dbt Silver layer, with DuckDB local parity.

Target future flow:

```text
Bronze CDC events -> dbt staging -> dbt Silver models
```

Current local-prep status:

* dbt project skeleton created.
* Bronze source contract defined.
* Staging models created with DuckDB/BigQuery-compatible macros.
* Silver models created with DuckDB/BigQuery-compatible macros.
* dbt schema tests documented.
* Local DuckDB execution verified against Bronze Parquet.

---

# 2. dbt Project Structure

```text
dbt_project/
├── dbt_project.yml
└── models/
    ├── sources.yml
    ├── staging/
    │   ├── stg_bronze_cdc_events.sql
    │   ├── stg_user_events.sql
    │   ├── stg_products_inventory_events.sql
    │   └── schema.yml
    └── silver/
        ├── silver_user_events.sql
        ├── silver_inventory_changes.sql
        ├── silver_products_inventory_current.sql
        └── schema.yml
```

---

# 3. Source Contract

The dbt source is:

```text
source('bronze', 'cdc_events')
```

Expected Bronze columns:

* kafka_topic
* kafka_partition
* kafka_offset
* raw_value
* debezium_op
* source_table
* before_json
* after_json
* bronze_ingested_at
* ingest_date

Current BigQuery configuration maps this source to the external table `ecom-etl-499516.bronze.cdc_events` over GCS Bronze Parquet.

---

# 4. Staging Models

## stg_bronze_cdc_events

Purpose:

* Normalize Bronze envelope metadata.
* Preserve raw Debezium JSON payloads.

## stg_user_events

Purpose:

* Parse `after_json` for `user_events`.
* Cast business columns into analytical types.

Important parsing:

```text
event_time: timestamp_micros(event_time)
price: numeric
```

## stg_products_inventory_events

Purpose:

* Parse `before_json` and `after_json` for inventory CDC.
* Preserve stock before/after values for update analysis.

---

# 5. Silver Models

## silver_user_events

Cleaned user event facts deduplicated by `event_id`.

## silver_inventory_changes

Inventory CDC change log with stock before/after and delta.

## silver_products_inventory_current

Latest known inventory state per product.

---

# 6. Local Prep Boundary

Completed without GCP:

* dbt folder structure
* model contracts
* adapter-aware SQL macros for DuckDB local and future BigQuery
* dbt schema tests
* source assumptions
* local DuckDB source view over Bronze Parquet
* `dbt run`
* `dbt test`

Completed on GCP/BigQuery:

* BigQuery datasets created
* External table over GCS Bronze created
* dbt BigQuery profile configured with OAuth + service account impersonation
* BigQuery `dbt run` passed
* BigQuery `dbt test` passed

---

# 7. Future BigQuery Variables

The source file supports these dbt vars:

```text
bronze_database
bronze_schema
```

Example future command:

```bash
dbt run --vars '{"bronze_database": "<gcp-project>", "bronze_schema": "bronze"}'
```
