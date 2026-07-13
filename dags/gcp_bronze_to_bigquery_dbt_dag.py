import os
from datetime import timedelta

import pendulum
from airflow import DAG
from airflow.operators.bash import BashOperator


ECOM_ETL_HOME = os.environ.get("ECOM_ETL_HOME", "/opt/ecom-etl")
SCHEDULES_ENABLED = os.environ.get("AIRFLOW_ENABLE_SCHEDULES", "false").lower() in {
    "1",
    "true",
    "yes",
}
GCP_DAG_SCHEDULE = (
    os.environ.get("GCP_DAG_SCHEDULE", "30 1 * * *") if SCHEDULES_ENABLED else None
)
AIRFLOW_DAG_TIMEZONE = os.environ.get("AIRFLOW_DAG_TIMEZONE", "Asia/Ho_Chi_Minh")
AIRFLOW_ALERT_EMAILS = [
    email.strip()
    for email in os.environ.get("AIRFLOW_ALERT_EMAIL", "").split(",")
    if email.strip()
]

DEFAULT_ARGS = {
    "owner": "data-engineering",
    "depends_on_past": False,
    "retries": 1,
    "retry_delay": timedelta(minutes=5),
}
if AIRFLOW_ALERT_EMAILS:
    DEFAULT_ARGS.update(
        email=AIRFLOW_ALERT_EMAILS,
        email_on_failure=True,
        email_on_retry=False,
    )


def project_command(command):
    return f"set -euo pipefail\ncd {ECOM_ETL_HOME}\n{command}\n"


with DAG(
    dag_id="gcp_bronze_to_bigquery_dbt",
    description="Upload Bronze Parquet to GCS, refresh BigQuery external Bronze, run dbt Silver/Gold, and validate warehouse smoke metrics.",
    default_args=DEFAULT_ARGS,
    start_date=pendulum.datetime(2026, 1, 1, tz=AIRFLOW_DAG_TIMEZONE),
    schedule=GCP_DAG_SCHEDULE,
    catchup=False,
    max_active_runs=1,
    dagrun_timeout=timedelta(
        hours=int(os.environ.get("AIRFLOW_DAG_RUN_TIMEOUT_HOURS", "4"))
    ),
    tags=["ecom-etl", "gcp", "bigquery", "dbt"],
) as dag:
    upload_bronze_to_gcs = BashOperator(
        task_id="upload_bronze_to_gcs",
        bash_command=project_command("scripts/upload_bronze_to_gcs.sh"),
    )

    create_bigquery_bronze_external_table = BashOperator(
        task_id="create_bigquery_bronze_external_table",
        bash_command=project_command("scripts/create_bigquery_bronze_external_table.sh"),
    )

    validate_bigquery_before_dbt = BashOperator(
        task_id="validate_bigquery_before_dbt",
        bash_command=project_command(
            "VALIDATION_SCOPE=bronze scripts/validate_bigquery_warehouse.sh"
        ),
    )

    run_bigquery_dbt = BashOperator(
        task_id="run_bigquery_dbt",
        bash_command=project_command("scripts/run_bigquery_dbt.sh"),
    )

    validate_bigquery_after_dbt = BashOperator(
        task_id="validate_bigquery_after_dbt",
        bash_command=project_command("scripts/validate_bigquery_warehouse.sh"),
    )

    (
        upload_bronze_to_gcs
        >> create_bigquery_bronze_external_table
        >> validate_bigquery_before_dbt
        >> run_bigquery_dbt
        >> validate_bigquery_after_dbt
    )
