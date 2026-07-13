{{ config(materialized='view') }}

select
    {{ ecom_cast('kafka_topic', ecom_string_type()) }} as kafka_topic,
    {{ ecom_cast('kafka_partition', ecom_int64_type()) }} as kafka_partition,
    {{ ecom_cast('kafka_offset', ecom_int64_type()) }} as kafka_offset,
    cast(kafka_timestamp as timestamp) as kafka_timestamp,
    {{ ecom_cast('kafka_timestamp_type', ecom_int64_type()) }} as kafka_timestamp_type,
    {{ ecom_cast('kafka_key', ecom_string_type()) }} as kafka_key,
    {{ ecom_cast('raw_value', ecom_string_type()) }} as raw_value,
    {{ ecom_cast('debezium_op', ecom_string_type()) }} as debezium_op,
    {{ ecom_cast('debezium_ts_ms', ecom_int64_type()) }} as debezium_ts_ms,
    {{ ecom_timestamp_millis(ecom_cast('debezium_ts_ms', ecom_int64_type())) }} as debezium_ts,
    {{ ecom_cast('source_connector', ecom_string_type()) }} as source_connector,
    {{ ecom_cast('source_name', ecom_string_type()) }} as source_name,
    {{ ecom_cast('source_db', ecom_string_type()) }} as source_db,
    {{ ecom_cast('source_schema', ecom_string_type()) }} as source_schema,
    {{ ecom_cast('source_table', ecom_string_type()) }} as source_table,
    {{ ecom_cast('source_lsn', ecom_int64_type()) }} as source_lsn,
    {{ ecom_cast('source_tx_id', ecom_int64_type()) }} as source_tx_id,
    {{ ecom_cast('source_snapshot', ecom_string_type()) }} as source_snapshot,
    {{ ecom_cast('before_json', ecom_string_type()) }} as before_json,
    {{ ecom_cast('after_json', ecom_string_type()) }} as after_json,
    cast(bronze_ingested_at as timestamp) as bronze_ingested_at,
    cast(ingest_hour as string) as ingest_hour,
    cast(ingest_date as date) as ingest_date
from {{ source('bronze', 'cdc_events') }}
where raw_value is not null
