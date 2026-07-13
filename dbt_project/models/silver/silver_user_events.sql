{{ config(materialized='table') }}

select
    event_id,
    event_time,
    event_type,
    product_id,
    category_id,
    category_code,
    brand,
    price,
    user_id,
    user_session,
    kafka_topic,
    kafka_partition,
    kafka_offset,
    kafka_timestamp,
    debezium_ts,
    source_lsn,
    source_tx_id,
    bronze_ingested_at,
    ingest_date
from {{ ref('stg_user_events') }}
qualify row_number() over (
    partition by event_id
    order by source_lsn desc, kafka_offset desc
) = 1
