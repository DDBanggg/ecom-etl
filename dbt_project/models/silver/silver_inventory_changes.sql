{{ config(materialized='table') }}

select
    product_id,
    before_stock_quantity,
    after_stock_quantity,
    after_stock_quantity - before_stock_quantity as stock_quantity_delta,
    before_last_updated,
    after_last_updated,
    debezium_op,
    kafka_topic,
    kafka_partition,
    kafka_offset,
    kafka_timestamp,
    debezium_ts,
    source_lsn,
    source_tx_id,
    bronze_ingested_at,
    ingest_date
from {{ ref('stg_products_inventory_events') }}
where debezium_op in ('c', 'u', 'd', 'r')
