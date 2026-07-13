# Project Structure

# 1. Overview

This document explains the structure and purpose of directories and important files in the Ecom-ETL project.

Purpose:

* Improve maintainability
* Help onboarding
* Improve AI project understanding
* Document architectural separation
* Reduce context ambiguity

---

# 2. Root Structure

```text
ecom-etl/
│
├── connectors/
├── database/
├── dags/
├── dbt_project/
├── docs/
├── scripts/
├── spark_jobs/
│
├── docker-compose.yml
├── requirements.txt
├── .env
├── .env.example
└── README.md
```

---

# 3. Directory Details

# connectors/

Purpose:

* Store Kafka Connect and Debezium connector configurations.

Current usage:

* Debezium PostgreSQL CDC connector.

Current structure:

```text
connectors/
└── debezium_connector/
    ├── postgres-connector.json
    └── postgres-connector-config.json
```

---

## postgres-connector.json

Purpose:

* Used for initial connector creation.

API usage:

```text
POST /connectors
```

Contains:

* connector name
* config wrapper object

---

## postgres-connector-config.json

Purpose:

* Used for updating connector configuration.

API usage:

```text
PUT /connectors/{name}/config
```

Contains:

* config only
* no wrapper object

---

# database/

Purpose:

* Store database-related resources.

Current structure:

```text
database/
└── init_scripts/
```

---

## init_scripts/

Purpose:

* Store PostgreSQL initialization scripts.

Behavior:

* Automatically executed during first PostgreSQL volume initialization.

Typical contents:

* schema creation
* table creation
* seed data (optional)

---

# dags/

Purpose:

* Store Airflow DAGs.

Current status:

* Local-prep DAG skeleton created.

Current key files:

```text
dags/local_bronze_to_dbt_dag.py
```

Planned usage:

* dbt orchestration
* scheduling workflows
* transformation automation

---

# dbt_project/

Purpose:

* Store dbt project files.

Sprint 3 local-prep status:

* dbt project skeleton created.
* Bronze source contract defined.
* Staging models created for Bronze CDC, user events, and inventory events.
* Silver models created for cleaned user events, inventory changes, and current inventory state.
* Gold models created for daily activity, revenue, product performance, funnel, and inventory metrics.
* dbt schema tests and model descriptions created.
* Local DuckDB execution verified against Bronze Parquet.

Current key files:

```text
dbt_project/dbt_project.yml
dbt_project/profiles.yml.example
dbt_project/macros/sql_compat.sql
dbt_project/models/sources.yml
dbt_project/models/staging/stg_bronze_cdc_events.sql
dbt_project/models/staging/stg_user_events.sql
dbt_project/models/staging/stg_products_inventory_events.sql
dbt_project/models/silver/silver_user_events.sql
dbt_project/models/silver/silver_inventory_changes.sql
dbt_project/models/silver/silver_products_inventory_current.sql
dbt_project/models/gold/gold_daily_events.sql
dbt_project/models/gold/gold_daily_revenue.sql
dbt_project/models/gold/gold_product_performance.sql
dbt_project/models/gold/gold_funnel_daily.sql
dbt_project/models/gold/gold_inventory_daily.sql
```

Current status:

* Local-prep models exist.
* Local DuckDB dbt run and dbt test pass.
* BigQuery dbt run and dbt test pass.
* Silver and Gold tables are available in BigQuery.

Planned usage:

* Silver models
* Gold models
* dbt tests
* dbt documentation

Planned structure:

```text
dbt_project/
├── models/
├── tests/
├── macros/
└── snapshots/
```

---

# docs/

Purpose:

* Store all project documentation.

Goals:

* AI-friendly documentation
* onboarding support
* technical tracking
* architectural explanation

Current files:

```text
docs/
├── architecture.md
├── roadmap.md
├── current_progress.md
├── setup.md
├── troubleshooting.md
├── decisions.md
└── project_structure.md
```

---

## architecture.md

Purpose:

* Explain overall system architecture.

Contains:

* pipeline design
* medallion architecture
* component explanations
* technology decisions

---

## roadmap.md

Purpose:

* Track sprint roadmap and milestones.

Contains:

* sprint goals
* planned tasks
* completion criteria

---

## current_progress.md

Purpose:

* Record current implementation status.

Contains:

* completed features
* current sprint state
* operational pipeline status
* remaining tasks

---

## setup.md

Purpose:

* Provide environment setup instructions.

Contains:

* Docker setup
* Kafka setup
* Debezium setup
* simulator usage
* verification commands

---

## troubleshooting.md

Purpose:

* Record known issues and fixes.

Contains:

* debugging commands
* common errors
* root causes
* resolutions

---

## decisions.md

Purpose:

* Document technical and architectural decisions.

Contains:

* technology choices
* trade-offs
* constraints
* reasoning

---

# scripts/

Purpose:

* Store ingestion and simulation scripts.

Current structure:

```text
scripts/
├── checkpoints/
└── data_simulator.py
```

---

## data_simulator.py

Purpose:

* Simulate near real-time eCommerce activity.

Current features:

* CSV batch processing
* PostgreSQL insertion
* inventory updates
* checkpoint resume
* configurable file input

Role in architecture:

```text
CSV → PostgreSQL
```

---

## checkpoints/

Purpose:

* Store simulator progress state.

Behavior:

* Save processed row count.
* Enable resume after interruption.

Important:

* Runtime-only data.
* Should not be committed to Git.

Recommended .gitignore:

```gitignore
checkpoints/
```

---

# spark_jobs/

Purpose:

* Store Spark Structured Streaming jobs.

Current status:

* Placeholder directory.

Planned usage:

* Kafka consumers
* Bronze Layer writers
* streaming transformations

Planned responsibilities:

* parse Debezium JSON
* write Parquet files
* checkpoint streaming jobs

---

# 4. Root Files

# docker-compose.yml

Purpose:

* Define Docker services and infrastructure.

Current implemented services:

* PostgreSQL
* Kafka
* Debezium

Current profile:

```text
ingest
```

Important features:

* PostgreSQL persistent volume
* Kafka KRaft configuration
* Debezium Connect setup

---

# requirements.txt

Purpose:

* Define Python dependencies.

Current dependencies:

* psycopg2-binary
* python-dotenv

Future planned additions:

* pyspark
* google-cloud-storage
* pandas extensions

---

# .env

Purpose:

* Store local environment variables.

Examples:

* PostgreSQL credentials
* local ports
* cloud configuration

Important:

* Should not be committed to Git.

---

# .env.example

Purpose:

* Provide template environment configuration.

Goal:

* Easier onboarding.

---

# README.md

Purpose:

* Main GitHub repository entry point.

Current status:

* Planned after project completion.

Future contents:

* quick overview
* architecture summary
* setup shortcuts
* screenshots/dashboard
* links to docs

---

# 5. Current Architectural Separation

Current implementation separation:

| Layer                | Directory    |
| -------------------- | ------------ |
| Connector configs    | connectors/  |
| Database resources   | database/    |
| Documentation        | docs/        |
| Ingestion scripts    | scripts/     |
| Streaming jobs       | spark_jobs/  |
| Transformation layer | dbt_project/ |
| Orchestration        | dags/        |

---

# 6. Runtime Checkpoints

Runtime checkpoints are stored at the project root:

```text
checkpoints/
├── simulator/
└── spark/
```

The `simulator/` directory stores Python simulator progress by CSV file.
The `spark/` directory stores Spark Structured Streaming checkpoint metadata and committed Kafka offsets.

Important:

* Checkpoints are runtime state.
* Checkpoints should not be committed to Git.
* The root `checkpoints/` directory is ignored by `.gitignore`.

---

# 7. Current Project Maturity

Current maturity level:

```text
Early-stage Modern Data Engineering Platform
```

Current implemented architecture:

```text
CSV → PostgreSQL → Debezium → Kafka
```

Next planned architecture layer:

```text
Kafka → Spark Structured Streaming → Bronze Layer
```
