# Sprint 4 Gold + Dashboard Local Prep

# 1. Objective

Implement analytics-ready Gold models in BigQuery and prepare dashboard definitions for Looker Studio.

Target future flow:

```text
Silver models -> Gold models -> Looker Studio dashboard
```

---

# 2. Gold Models

Current local-prep Gold models:

```text
dbt_project/models/gold/gold_daily_events.sql
dbt_project/models/gold/gold_daily_revenue.sql
dbt_project/models/gold/gold_product_performance.sql
dbt_project/models/gold/gold_funnel_daily.sql
dbt_project/models/gold/gold_inventory_daily.sql
```

---

# 3. Metric Definitions

## Daily Activity

Source model:

```text
gold_daily_events
```

Metrics:

* total_events
* view_events
* cart_events
* purchase_events
* active_users
* active_sessions
* active_products

## Daily Revenue

Source model:

```text
gold_daily_revenue
```

Metrics:

* purchase_events
* purchasing_users
* purchasing_sessions
* gross_revenue
* avg_purchase_price

## Product Performance

Source model:

```text
gold_product_performance
```

Metrics:

* total_events
* view_events
* cart_events
* purchase_events
* gross_revenue
* view_to_cart_rate
* cart_to_purchase_rate
* view_to_purchase_rate

## Funnel

Source model:

```text
gold_funnel_daily
```

Metrics:

* sessions
* view_sessions
* cart_sessions
* purchase_sessions
* view_to_cart_session_rate
* cart_to_purchase_session_rate
* view_to_purchase_session_rate

## Inventory

Source model:

```text
gold_inventory_daily
```

Metrics:

* inventory_change_events
* inventory_insert_events
* inventory_update_events
* stock_decrease_events
* stock_increase_events
* net_stock_quantity_delta
* changed_products

---

# 4. Dashboard Specification

Implemented Looker Studio pages:

## Executive Overview

* KPI cards: gross revenue, purchase events, active users, conversion rate.
* Daily trend: total events and purchase events.
* Revenue trend: gross revenue by day.

## Funnel Analysis

* Funnel chart: view sessions -> cart sessions -> purchase sessions.
* Daily conversion rates.
* Session counts by funnel stage.

## Product Performance

* Top products by revenue.
* Top products by purchase events.
* Product conversion rates.
* Brand/category filters.

## Inventory Monitoring

* Daily stock movement.
* Products with largest stock decreases.
* Inventory update event volume.

---

# 5. Local Prep Boundary

Completed without GCP:

* Gold model SQL
* Gold schema tests
* Metric definitions
* Dashboard page specification
* Local Gold execution through DuckDB
* Local Gold dbt tests

Completed on BigQuery:

* Gold models executed in BigQuery
* Gold schema tests passed in BigQuery
* Metrics validated on current sample warehouse tables

Completed in Looker Studio on 2026-07-13:

* Connected the report to BigQuery Gold tables.
* Built and validated four report pages: Executive Overview, Funnel Analysis,
  Product Performance, and Inventory Monitoring.
* Added `gold_product_performance` as a dedicated product-level data source.
* Validated current smoke metrics: gross revenue `123.45`, one purchase event,
  one active user, four inventory changes, and net stock delta `-9`.

Report: [Ecom ETL Analytics Dashboard](https://lookerstudio.google.com/reporting/ec6473ee-433c-4ce8-bdde-26b789ff2ef6)

Dashboard evidence:

![Executive Overview](images/looker-dashboard-overview.png)

![Funnel Analysis](images/looker-dashboard-funnel.png)

![Product Performance](images/looker-dashboard-product-performance.png)

![Inventory Monitoring](images/looker-dashboard-inventory.png)
