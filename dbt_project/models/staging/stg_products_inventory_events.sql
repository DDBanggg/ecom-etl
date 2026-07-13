{{ config(materialized='view') }}

with source as (
    select *
    from {{ ref('stg_bronze_cdc_events') }}
    where source_table = 'products_inventory'
      and debezium_op in ('c', 'u', 'd', 'r')
)

select
    coalesce(
        {{ ecom_safe_cast(ecom_json_value('after_json', '$.product_id'), ecom_int64_type()) }},
        {{ ecom_safe_cast(ecom_json_value('before_json', '$.product_id'), ecom_int64_type()) }}
    ) as product_id,
    {{ ecom_safe_cast(ecom_json_value('before_json', '$.stock_quantity'), ecom_int64_type()) }} as before_stock_quantity,
    {{ ecom_safe_cast(ecom_json_value('after_json', '$.stock_quantity'), ecom_int64_type()) }} as after_stock_quantity,
    {{ ecom_timestamp_micros(ecom_safe_cast(ecom_json_value('before_json', '$.last_updated'), ecom_int64_type())) }} as before_last_updated,
    {{ ecom_timestamp_micros(ecom_safe_cast(ecom_json_value('after_json', '$.last_updated'), ecom_int64_type())) }} as after_last_updated,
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
from source
