# Technical Decisions

# 1. Purpose

This document records important architectural and technical decisions made during development of the Ecom-ETL project.

Purpose:

* Preserve technical reasoning
* Explain architectural choices
* Improve maintainability
* Help future development
* Improve AI project understanding
* Support portfolio and project explanation

---

# 2. Project Philosophy

## Main Goal

The project prioritizes:

* Modern Data Engineering architecture
* CDC implementation
* Streaming workflow
* Lakehouse concepts
* End-to-end pipeline demonstration

The project is intentionally designed more as:

```text
Architecture Demonstration + Portfolio Project
```

rather than:

```text
Production-scale enterprise platform
```

---

# 3. Near Real-Time Instead of Full Real-Time

## Decision

Use:

```text
Near real-time streaming
```

instead of strict real-time processing.

---

## Reasons

### Resource Constraints

Current machine:

* 16GB RAM

Running simultaneously:

* Kafka
* Debezium
* Spark
* Airflow

would be resource-intensive.

---

### Simpler Development

Near real-time architecture:

* Easier to debug
* Easier to demonstrate
* More stable locally

---

### Portfolio Value

Near real-time CDC streaming still demonstrates:

* Event-driven architecture
* Streaming ingestion
* Modern DE workflows
* CDC concepts

which satisfies the project goals.

---

# 4. Why PostgreSQL?

## Decision

Use PostgreSQL as OLTP source database.

---

## Reasons

### Debezium Compatibility

PostgreSQL integrates very well with Debezium.

Supports:

* WAL-based CDC
* Logical replication
* Stable connector ecosystem

---

### Real CDC Demonstration

PostgreSQL enables:

```text
Real CDC
```

instead of simulated polling.

---

### Industry Relevance

PostgreSQL is commonly used in:

* transactional systems
* analytics pipelines
* CDC architectures

---

# 5. Why Debezium?

## Decision

Use Debezium for CDC.

---

## Reasons

### True CDC

Debezium captures:

* INSERT
* UPDATE
* DELETE

from PostgreSQL WAL.

This is significantly better than:

* polling database tables
* timestamp-based extraction

---

### Kafka Integration

Debezium integrates naturally with Kafka Connect.

---

### Portfolio Value

Debezium is widely recognized in:

* streaming architectures
* event-driven systems
* modern DE stacks

---

# 6. Why Kafka?

## Decision

Use Kafka as event streaming layer.

---

## Reasons

### Streaming Architecture

Kafka enables:

* event buffering
* decoupled systems
* replayable events
* multiple consumers

---

### Industry Standard

Kafka is one of the most important tools in:

* streaming systems
* modern DE pipelines
* CDC architectures

---

### Learning Goals

Kafka was selected to learn:

* event-driven design
* streaming workflows
* Kafka topic management
* consumer patterns

---

# 7. Why Kafka KRaft Mode?

## Decision

Use:

```text
KRaft mode
```

instead of ZooKeeper.

---

## Reasons

### Simpler Architecture

KRaft removes:

* ZooKeeper dependency
* additional infrastructure complexity

---

### Modern Kafka Standard

KRaft is the future direction of Kafka.

---

### Better for Local Development

Single-node KRaft setup:

* simpler
* lighter
* easier to manage

---

# 8. Why Spark Structured Streaming?

## Decision

Keep Spark in the architecture.

---

## Reasons

### Streaming Demonstration

Spark demonstrates:

* streaming ingestion
* streaming transformations
* structured streaming workflows

---

### Industry Relevance

Spark remains one of the most recognized DE tools.

---

### Lakehouse Workflow

Spark integrates naturally with:

* Bronze Layer
* Parquet
* Lakehouse concepts

---

## Constraints

Potential issue:

* resource usage on 16GB RAM machine.

Mitigation strategy:

* lightweight Spark configuration
* separate workload profiles
* avoid running unnecessary services simultaneously

---

# 9. Why GCS + BigQuery?

## Decision

Use:

* GCS for storage
* BigQuery for analytics

---

## Reasons

### Lakehouse Separation

GCS:

* raw storage
* historical files
* Bronze layer

BigQuery:

* analytics
* SQL transformations
* reporting

---

### dbt Compatibility

BigQuery integrates very well with dbt.

---

### Free Tier Potential

Architecture attempts to remain within:

* low-cost
* free-tier-friendly

constraints.

---

# 10. Why dbt?

## Decision

Use dbt for transformations.

---

## Reasons

### Learn Modern Analytics Engineering

Goals:

* SQL-based transformation workflow
* model-based transformations
* modular data models

---

### Testing Support

dbt supports:

* uniqueness tests
* null tests
* relationship tests

---

### Industry Relevance

dbt is widely used in:

* modern analytics stacks
* cloud data warehouses

---

# 11. Why Medallion Architecture?

## Decision

Use:

```text
Bronze → Silver → Gold
```

architecture.

---

## Reasons

### Modern DE Standard

Medallion architecture is common in:

* Databricks ecosystems
* Lakehouse architectures
* modern analytics engineering

---

### Clear Separation

Bronze:

* raw immutable data

Silver:

* cleaned structured data

Gold:

* business-ready metrics

---

### Easier Debugging

Layer separation improves:

* observability
* debugging
* maintainability

---

# 12. Why Python Data Simulator?

## Decision

Use custom Python simulator instead of static batch ingestion.

---

## Reasons

### CDC Demonstration

Continuous inserts/updates generate:

* WAL activity
* CDC events
* streaming behavior

---

### Near Real-Time Simulation

The simulator approximates:

* live eCommerce activity
* transactional updates

---

### Learning Goals

The simulator helps practice:

* batch processing
* checkpointing
* ingestion workflows

---

# 13. Why Checkpoint Resume?

## Decision

Implement checkpoint tracking.

---

## Reasons

### Large Dataset

Dataset size:

* multiple GB
* millions of rows

Restarting from the beginning repeatedly is inefficient.

---

### Fault Recovery

Checkpointing improves:

* recovery
* restart behavior
* development workflow

---

# 14. Why Separate Connector Files?

## Decision

Use separate files:

```text
postgres-connector.json
postgres-connector-config.json
```

---

## Reasons

### Kafka Connect API Differences

POST requires:

```json
{
  "name": "...",
  "config": { ... }
}
```

PUT /config requires:

```json
{ ... }
```

---

### Easier Maintenance

Separate files reduce:

* configuration mistakes
* update confusion
* payload errors

---

# 15. Why Markdown Documentation?

## Decision

Use:

```text
Markdown (.md)
```

as primary project documentation format.

---

## Reasons

### AI-Friendly

Markdown is:

* lightweight
* semantic
* token efficient
* easy to parse

---

### Git-Friendly

Markdown supports:

* diff tracking
* version control
* collaboration

---

### Portfolio-Friendly

GitHub renders Markdown naturally.

---

# 16. Current Constraints

## Hardware Constraints

Current machine:

* 16GB RAM

Potential bottlenecks:

* Spark
* Kafka
* Debezium
* Airflow simultaneously

---

## Current Mitigation Strategy

Use:

* lightweight configs
* separate workloads
* incremental implementation

---

# 17. Future Planned Decisions

Future architectural decisions planned:

* Spark deployment strategy
* Airflow orchestration strategy
* GCS partitioning strategy
* BigQuery table strategy
* dbt model materialization strategy
* Dashboard metric design

---

# 18. Current Architecture Summary

Current operational architecture:

```text
CSV → PostgreSQL → Debezium → Kafka
```

Current major achievement:

```text
Real CDC pipeline successfully operational
```

Next major
