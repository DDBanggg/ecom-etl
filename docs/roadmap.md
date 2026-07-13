# Project Roadmap

# 1. Project Goal

Build an end-to-end modern Data Engineering pipeline using:

* CDC (Change Data Capture)
* Kafka streaming
* Spark Structured Streaming
* Lakehouse architecture
* BigQuery
* dbt
* Airflow
* Dashboard analytics

Main focus areas:

* CDC
* Streaming architecture
* Modern DE workflow
* Medallion architecture
* Real-world pipeline simulation

---

# 2. High-Level Roadmap

```text
Sprint 1
Source Simulation + CDC Foundation

Sprint 2
Streaming Bronze Layer

Sprint 3
BigQuery + dbt Silver Layer

Sprint 4
Gold Layer + Dashboard

Sprint 5
Airflow Orchestration
```

---

# 3. Sprint Breakdown

# Sprint 1 — Source Simulation + CDC Foundation

## Objective

Build the ingestion foundation and real CDC pipeline.

## Main Components

* Python simulator
* PostgreSQL
* Kafka
* Debezium

## Planned Tasks

### Infrastructure

* Setup Docker Compose
* Configure PostgreSQL
* Enable logical replication
* Setup Kafka in KRaft mode
* Setup Debezium Connect

### Database

* Create OLTP schema
* Create user_events table
* Create products_inventory table

### Simulator

* CSV batch processing
* Batch insert logic
* Inventory initialization
* Inventory deduction logic
* Checkpoint resume system
* CLI file selection

### CDC

* Register Debezium connector
* Verify Kafka topics
* Verify INSERT CDC
* Verify UPDATE CDC

## Expected Output

```text
CSV → PostgreSQL → Debezium → Kafka
```

## Completion Criteria

* PostgreSQL operational
* Kafka operational
* Debezium operational
* CDC messages visible in Kafka
* INSERT events verified
* UPDATE events verified

---

# Sprint 2 — Streaming Bronze Layer

## Objective

Build streaming ingestion into Bronze Lakehouse layer.

## Main Components

* Spark Structured Streaming
* Kafka Consumer
* GCS Bronze Layer

## Planned Tasks

### Spark Setup

* Setup Spark environment
* Configure Spark Kafka integration
* Configure Spark streaming checkpoints

### Kafka Consumption

* Read CDC Kafka topics
* Parse Debezium JSON messages
* Handle schema mapping

### Bronze Layer

* Write Parquet files
* Configure partitioning
* Organize Bronze folder structure

### Streaming

* Continuous streaming writes
* Streaming checkpoint recovery
* Basic fault tolerance

## Expected Output

```text
Kafka → Spark Streaming → GCS Bronze
```

## Completion Criteria

* Spark reads Kafka successfully
* Debezium JSON parsed correctly
* Bronze Parquet files generated
* Streaming pipeline stable

---

# Sprint 3 — BigQuery + dbt Silver Layer

## Objective

Create cleaned analytical data layer.

## Main Components

* BigQuery
* dbt
* Silver models

## Planned Tasks

### BigQuery

* Create datasets
* Create external tables
* Connect Bronze data

### dbt Setup

* Initialize dbt project
* Configure BigQuery profile
* Configure model structure

### Silver Models

* Clean raw CDC data
* Deduplicate events
* Normalize schemas
* Type casting
* Standardize timestamps

### Data Quality

* Add dbt tests
* Validate uniqueness
* Validate null constraints

## Expected Output

```text
Bronze → Silver
```

## Completion Criteria

* BigQuery operational
* dbt operational
* Silver models generated
* Data quality tests passing

---

# Sprint 4 — Gold Layer + Dashboard

## Objective

Build analytics-ready business layer.

## Main Components

* dbt Gold models
* Looker Studio

## Planned Tasks

### Gold Models

* Funnel analysis
* Revenue metrics
* Product popularity
* User activity analysis
* Inventory metrics

### Aggregations

* Daily metrics
* Product trends
* Conversion calculations
* Purchase behavior analysis

### Dashboard

* Build Looker Studio dashboard
* Connect BigQuery
* Create visualizations

## Expected Output

```text
Silver → Gold → Dashboard
```

## Completion Criteria

* Gold models operational
* Dashboard connected
* Metrics visualized
* End-to-end analytics working

---

# Sprint 5 — Airflow Orchestration

## Objective

Automate orchestration and workflow management.

## Main Components

* Airflow
* DAG orchestration

## Planned Tasks

### Airflow Setup

* Setup Airflow environment
* Configure Docker services

### DAGs

* Bronze ingestion workflow
* dbt execution workflow
* Scheduled transformations

### Automation

* Retry policies
* Failure handling
* Logging
* Scheduling

## Expected Output

```text
Automated End-to-End Pipeline
```

## Completion Criteria

* DAGs operational
* Scheduled transformations working
* Automated orchestration functional

---

# 4. Stretch Goals

Possible future improvements:

## Advanced Streaming

* Watermarking
* Late event handling
* Streaming aggregations

## Data Quality

* Great Expectations integration
* Advanced monitoring

## Infrastructure

* Terraform setup
* Kubernetes deployment
* CI/CD pipeline

## Analytics

* Recommendation metrics
* User segmentation
* Real-time dashboard updates

---

# 5. Current Roadmap Status

## Current Sprint

```text
Sprint 5 production activation
```

## Current State

Completed:

* Sprint 1 CDC foundation: PostgreSQL, Kafka, Debezium, simulator, checkpoint resume.
* Sprint 2 Bronze streaming: Spark Structured Streaming writes validated Bronze Parquet.
* Sprint 3 BigQuery + dbt Silver: BigQuery external Bronze table, Silver models, dbt tests.
* Sprint 4 Gold layer: Gold dbt models executed on BigQuery with tests passing.
* Sprint 4 dashboard: four Looker Studio pages connected to BigQuery Gold tables and visually validated.
* Sprint 5 orchestration: local and GCP Airflow DAGs completed end-to-end runtime validation.
* Sprint 5 hardening: environment-gated schedules, optional email alerts, external health monitoring, DAG concurrency/timeouts, and BigQuery query caps.
* GCS and BigQuery Bronze retention configuration is implemented in preview-first mode.
* BigQuery warehouse smoke validation passes after the GCP DAG refresh.
* Dashboard and Airflow portfolio screenshots are stored under `docs/images`.

In Progress:

* Production activation: schedule enablement, SMTP configuration, external monitor scheduling, and explicit retention-policy application.

Next Step:

```text
Review and activate the prepared production controls
```

---

# 6. Technical Priorities

## Highest Priority

* CDC
* Streaming architecture
* Spark integration
* dbt workflow

## Medium Priority

* Dashboard
* Airflow orchestration

## Lower Priority

* Advanced production optimization
* Infrastructure scaling

---

# 7. Success Criteria

The project is considered successful if:

* CDC pipeline works reliably
* Streaming ingestion works continuously
* Bronze/Silver/Gold architecture operational
* dbt transformations operational
* End-to-end data flow demonstrated
* Dashboard visualizes analytical metrics
* Architecture can be explained clearly during demo
