# Architecture Documentation

# 1. Project Overview

## Project Name

Ecom-ETL — Modern Data Engineering Pipeline with CDC and Lakehouse Architecture

## Main Objective

Build a near real-time Data Engineering pipeline that demonstrates:

* Change Data Capture (CDC)
* Event streaming architecture
* Modern Lakehouse concepts
* Medallion Architecture (Bronze / Silver / Gold)
* Cloud data warehousing
* dbt transformation workflow
* End-to-end orchestration

The project is designed primarily for:

* Data Engineering portfolio
* Architecture demonstration
* Learning modern DE tools and workflows

---

# 2. Dataset

## Dataset Name

ECommerce Behavior Data from Multi Category Store

## Source

Kaggle

## Characteristics

* Large-scale eCommerce event dataset
* Approximate compressed size: 5–6 GB
* Contains user interaction events:

  * view
  * cart
  * purchase

---

# 3. High-Level Architecture

```text
CSV Dataset
    ↓
Python Data Simulator
    ↓
PostgreSQL
    ↓
Debezium CDC
    ↓
Kafka Topics
    ↓
Spark Structured Streaming
    ↓
Google Cloud Storage (Bronze Layer)
    ↓
BigQuery External Tables
    ↓
dbt Silver Layer
    ↓
dbt Gold Layer
    ↓
Looker Studio Dashboard
```

---

# 4. Architecture Layers

# Source Layer

## Python Data Simulator

Purpose:

* Simulate near real-time eCommerce events
* Feed PostgreSQL continuously
* Generate INSERT and UPDATE operations for CDC

Key Features:

* Batch CSV processing
* Checkpoint resume system
* Inventory update simulation
* Configurable CSV file selection

---

# OLTP Layer

## PostgreSQL

Purpose:

* Act as operational transactional database
* Serve as CDC source database

Main Tables:

* user_events
* products_inventory

Important Configuration:

```text
wal_level=logical
```

Reason:

* Required for logical replication and Debezium CDC.

---

# CDC Layer

## Debezium

Purpose:

* Capture PostgreSQL WAL changes
* Convert database changes into Kafka events

Captured Operations:

* INSERT
* UPDATE
* DELETE (planned support)

Current CDC Scope:

* public.user_events
* public.products_inventory

---

# Streaming Layer

## Kafka (KRaft Mode)

Purpose:

* Distributed streaming broker
* Event transport layer
* Buffer between CDC and stream processing

Current Topics:

```text
ecom.public.user_events
ecom.public.products_inventory
```

Kafka Mode:

* KRaft (without ZooKeeper)

Reason:

* Simpler architecture
* Modern Kafka standard
* Better for portfolio demonstration

---

# Stream Processing Layer

## Spark Structured Streaming

Purpose:

* Consume Kafka CDC streams
* Parse Debezium JSON events
* Write streaming data into Bronze Layer

Planned Processing:

* JSON parsing
* Schema normalization
* Timestamp handling
* Partitioning
* Streaming writes

---

# Lakehouse Layer

# Bronze Layer

Purpose:

* Store raw streaming CDC data
* Immutable historical storage
* Minimal transformations

Storage:

* Google Cloud Storage
* Parquet format

Characteristics:

* Append-only
* Raw event preservation
* Partitioned storage

---

# Silver Layer

Purpose:

* Clean and standardized data
* Business-ready structured tables

Technology:

* BigQuery
* dbt

Planned Operations:

* Deduplication
* Type casting
* Null handling
* Data normalization

---

# Gold Layer

Purpose:

* Analytics-ready models
* Aggregated business metrics
* Dashboard optimization

Technology:

* dbt
* BigQuery

Planned Metrics:

* Funnel analysis
* Product popularity
* Revenue analysis
* Inventory monitoring
* User activity analysis

---

# Visualization Layer

## Looker Studio

Purpose:

* Final analytics visualization
* Dashboard presentation

Planned Dashboards:

* Sales metrics
* Funnel conversion
* User activity
* Product trends

---

# 5. Medallion Architecture

```text
Bronze → Silver → Gold
```

## Bronze

Raw streaming data.

## Silver

Cleaned and standardized analytical data.

## Gold

Business-level aggregated metrics and dashboards.

---

# 6. Containerization

## Docker + Docker Compose

Purpose:

* Reproducible local environment
* Service isolation
* Easier orchestration

Current Ingest Services:

* PostgreSQL
* Kafka
* Debezium

Planned Future Services:

* Spark
* Airflow

---

# 7. Design Decisions

## Why Debezium?

Reasons:

* Real CDC implementation
* WAL-based replication
* Industry-standard CDC tool
* Strong Kafka integration

---

## Why Kafka?

Reasons:

* Event-driven architecture
* Replay capability
* Decoupled pipeline design
* Streaming scalability

---

## Why Spark?

Reasons:

* Demonstrate streaming capability
* Industry-standard DE tool
* Structured Streaming integration

---

## Why dbt?

Reasons:

* Modern analytics engineering workflow
* SQL-first transformation layer
* Data quality testing support
* BigQuery integration

---

# 8. Current Architecture Status

Current operational pipeline:

```text
CSV → PostgreSQL → Debezium → Kafka
```

Verified:

* PostgreSQL logical replication
* Debezium connector
* Kafka topic creation
* CDC event streaming
* Kafka message consumption

Current CDC status:

* INSERT CDC verified
* UPDATE CDC testing in progress

---

# 9. Next Architecture Step

Next target:

```text
Kafka → Spark Structured Streaming → Bronze Layer
```

Next implementation goals:

* Spark Kafka consumer
* Debezium JSON parsing
* Bronze Parquet output
* Streaming checkpointing
