{{ config(materialized='table') }}

select
    product_id,
    after_stock_quantity as stock_quantity,
    after_last_updated as last_updated,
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
where debezium_op in ('c', 'u', 'r')
  and after_stock_quantity is not null
qualify row_number() over (
    partition by product_id
    order by source_lsn desc, kafka_offset desc
) = 1
