{{ config(materialized='table') }}

select
    product_id,
    any_value(category_id) as category_id,
    any_value(category_code) as category_code,
    any_value(brand) as brand,
    count(*) as total_events,
    {{ ecom_count_if("event_type = 'view'") }} as view_events,
    {{ ecom_count_if("event_type = 'cart'") }} as cart_events,
    {{ ecom_count_if("event_type = 'purchase'") }} as purchase_events,
    count(distinct user_id) as unique_users,
    sum({{ ecom_if("event_type = 'purchase'", 'price', '0') }}) as gross_revenue,
    {{ ecom_safe_divide(ecom_count_if("event_type = 'cart'"), "nullif(" ~ ecom_count_if("event_type = 'view'") ~ ", 0)") }} as view_to_cart_rate,
    {{ ecom_safe_divide(ecom_count_if("event_type = 'purchase'"), "nullif(" ~ ecom_count_if("event_type = 'cart'") ~ ", 0)") }} as cart_to_purchase_rate,
    {{ ecom_safe_divide(ecom_count_if("event_type = 'purchase'"), "nullif(" ~ ecom_count_if("event_type = 'view'") ~ ", 0)") }} as view_to_purchase_rate
from {{ ref('silver_user_events') }}
group by product_id
