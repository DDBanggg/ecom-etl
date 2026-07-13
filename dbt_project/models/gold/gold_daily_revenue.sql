{{ config(materialized='table') }}

select
    date(event_time) as revenue_date,
    count(*) as purchase_events,
    count(distinct user_id) as purchasing_users,
    count(distinct user_session) as purchasing_sessions,
    sum(price) as gross_revenue,
    avg(price) as avg_purchase_price
from {{ ref('silver_user_events') }}
where event_type = 'purchase'
group by revenue_date
