{{ config(materialized='view') }}

with source as (
    select *
    from {{ ref('stg_bronze_cdc_events') }}
    where source_table = 'user_events'
      and after_json is not null
      and debezium_op in ('c', 'u', 'r')
)

select
    {{ ecom_safe_cast(ecom_json_value('after_json', '$.event_id'), ecom_int64_type()) }} as event_id,
    {{ ecom_timestamp_micros(ecom_safe_cast(ecom_json_value('after_json', '$.event_time'), ecom_int64_type())) }} as event_time,
    {{ ecom_cast(ecom_json_value('after_json', '$.event_type'), ecom_string_type()) }} as event_type,
    {{ ecom_safe_cast(ecom_json_value('after_json', '$.product_id'), ecom_int64_type()) }} as product_id,
    {{ ecom_safe_cast(ecom_json_value('after_json', '$.category_id'), ecom_int64_type()) }} as category_id,
    {{ ecom_cast(ecom_json_value('after_json', '$.category_code'), ecom_string_type()) }} as category_code,
    {{ ecom_cast(ecom_json_value('after_json', '$.brand'), ecom_string_type()) }} as brand,
    {{ ecom_safe_cast(ecom_json_value('after_json', '$.price'), ecom_numeric_type()) }} as price,
    {{ ecom_safe_cast(ecom_json_value('after_json', '$.user_id'), ecom_int64_type()) }} as user_id,
    {{ ecom_cast(ecom_json_value('after_json', '$.user_session'), ecom_string_type()) }} as user_session,
    kafka_topic,
    kafka_partition,
    kafka_offset,
    kafka_timestamp,
    debezium_op,
    debezium_ts,
    source_lsn,
    source_tx_id,
    bronze_ingested_at,
    ingest_date
from source
