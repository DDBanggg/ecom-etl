{{ config(materialized='table') }}

with session_events as (
    select
        date(event_time) as event_date,
        user_session,
        max({{ ecom_if("event_type = 'view'", '1', '0') }}) as has_view,
        max({{ ecom_if("event_type = 'cart'", '1', '0') }}) as has_cart,
        max({{ ecom_if("event_type = 'purchase'", '1', '0') }}) as has_purchase
    from {{ ref('silver_user_events') }}
    where user_session is not null
    group by event_date, user_session
)

select
    event_date,
    count(*) as sessions,
    sum(has_view) as view_sessions,
    sum(has_cart) as cart_sessions,
    sum(has_purchase) as purchase_sessions,
    {{ ecom_safe_divide('sum(has_cart)', 'nullif(sum(has_view), 0)') }} as view_to_cart_session_rate,
    {{ ecom_safe_divide('sum(has_purchase)', 'nullif(sum(has_cart), 0)') }} as cart_to_purchase_session_rate,
    {{ ecom_safe_divide('sum(has_purchase)', 'nullif(sum(has_view), 0)') }} as view_to_purchase_session_rate
from session_events
group by event_date
