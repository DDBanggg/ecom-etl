{{ config(materialized='table') }}

select
    date(event_time) as event_date,
    count(*) as total_events,
    {{ ecom_count_if("event_type = 'view'") }} as view_events,
    {{ ecom_count_if("event_type = 'cart'") }} as cart_events,
    {{ ecom_count_if("event_type = 'purchase'") }} as purchase_events,
    count(distinct user_id) as active_users,
    count(distinct user_session) as active_sessions,
    count(distinct product_id) as active_products
from {{ ref('silver_user_events') }}
group by event_date
