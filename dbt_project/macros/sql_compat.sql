{% macro ecom_string_type() -%}
  {{ return(adapter.dispatch('ecom_string_type')()) }}
{%- endmacro %}

{% macro default__ecom_string_type() -%}
string
{%- endmacro %}

{% macro duckdb__ecom_string_type() -%}
varchar
{%- endmacro %}

{% macro ecom_int64_type() -%}
  {{ return(adapter.dispatch('ecom_int64_type')()) }}
{%- endmacro %}

{% macro default__ecom_int64_type() -%}
int64
{%- endmacro %}

{% macro duckdb__ecom_int64_type() -%}
bigint
{%- endmacro %}

{% macro ecom_numeric_type() -%}
  {{ return(adapter.dispatch('ecom_numeric_type')()) }}
{%- endmacro %}

{% macro default__ecom_numeric_type() -%}
numeric
{%- endmacro %}

{% macro duckdb__ecom_numeric_type() -%}
decimal(18, 2)
{%- endmacro %}

{% macro ecom_cast(expression, data_type) -%}
cast({{ expression }} as {{ data_type }})
{%- endmacro %}

{% macro ecom_safe_cast(expression, data_type) -%}
  {{ return(adapter.dispatch('ecom_safe_cast')(expression, data_type)) }}
{%- endmacro %}

{% macro default__ecom_safe_cast(expression, data_type) -%}
safe_cast({{ expression }} as {{ data_type }})
{%- endmacro %}

{% macro duckdb__ecom_safe_cast(expression, data_type) -%}
try_cast({{ expression }} as {{ data_type }})
{%- endmacro %}

{% macro ecom_json_value(expression, path) -%}
  {{ return(adapter.dispatch('ecom_json_value')(expression, path)) }}
{%- endmacro %}

{% macro default__ecom_json_value(expression, path) -%}
json_value({{ expression }}, '{{ path }}')
{%- endmacro %}

{% macro duckdb__ecom_json_value(expression, path) -%}
json_extract_string({{ expression }}, '{{ path }}')
{%- endmacro %}

{% macro ecom_timestamp_millis(expression) -%}
  {{ return(adapter.dispatch('ecom_timestamp_millis')(expression)) }}
{%- endmacro %}

{% macro default__ecom_timestamp_millis(expression) -%}
timestamp_millis({{ expression }})
{%- endmacro %}

{% macro duckdb__ecom_timestamp_millis(expression) -%}
cast(to_timestamp({{ expression }} / 1000.0) as timestamp)
{%- endmacro %}

{% macro ecom_timestamp_micros(expression) -%}
  {{ return(adapter.dispatch('ecom_timestamp_micros')(expression)) }}
{%- endmacro %}

{% macro default__ecom_timestamp_micros(expression) -%}
timestamp_micros({{ expression }})
{%- endmacro %}

{% macro duckdb__ecom_timestamp_micros(expression) -%}
cast(to_timestamp({{ expression }} / 1000000.0) as timestamp)
{%- endmacro %}

{% macro ecom_count_if(condition) -%}
  {{ return(adapter.dispatch('ecom_count_if')(condition)) }}
{%- endmacro %}

{% macro default__ecom_count_if(condition) -%}
countif({{ condition }})
{%- endmacro %}

{% macro duckdb__ecom_count_if(condition) -%}
count(*) filter (where {{ condition }})
{%- endmacro %}

{% macro ecom_if(condition, true_expression, false_expression) -%}
  {{ return(adapter.dispatch('ecom_if')(condition, true_expression, false_expression)) }}
{%- endmacro %}

{% macro default__ecom_if(condition, true_expression, false_expression) -%}
if({{ condition }}, {{ true_expression }}, {{ false_expression }})
{%- endmacro %}

{% macro duckdb__ecom_if(condition, true_expression, false_expression) -%}
case when {{ condition }} then {{ true_expression }} else {{ false_expression }} end
{%- endmacro %}

{% macro ecom_safe_divide(numerator, denominator) -%}
  {{ return(adapter.dispatch('ecom_safe_divide')(numerator, denominator)) }}
{%- endmacro %}

{% macro default__ecom_safe_divide(numerator, denominator) -%}
safe_divide({{ numerator }}, {{ denominator }})
{%- endmacro %}

{% macro duckdb__ecom_safe_divide(numerator, denominator) -%}
case
  when {{ denominator }} is null or {{ denominator }} = 0 then null
  else {{ numerator }}::double / {{ denominator }}
end
{%- endmacro %}
