{{ config(materialized='table') }}

select
    date(coalesce(after_last_updated, before_last_updated, debezium_ts)) as inventory_date,
    count(*) as inventory_change_events,
    {{ ecom_count_if("debezium_op = 'c'") }} as inventory_insert_events,
    {{ ecom_count_if("debezium_op = 'u'") }} as inventory_update_events,
    {{ ecom_count_if("stock_quantity_delta < 0") }} as stock_decrease_events,
    {{ ecom_count_if("stock_quantity_delta > 0") }} as stock_increase_events,
    sum(stock_quantity_delta) as net_stock_quantity_delta,
    sum(abs(stock_quantity_delta)) as total_abs_stock_quantity_delta,
    count(distinct product_id) as changed_products
from {{ ref('silver_inventory_changes') }}
group by inventory_date
