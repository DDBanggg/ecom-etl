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
LOCAL_DAG_SCHEDULE = (
    os.environ.get("LOCAL_DAG_SCHEDULE", "0 1 * * *") if SCHEDULES_ENABLED else None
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
    dag_id="local_bronze_to_dbt",
    description="Run local Bronze ingestion, validation, inspection, and dbt Silver/Gold checks.",
    default_args=DEFAULT_ARGS,
    start_date=pendulum.datetime(2026, 1, 1, tz=AIRFLOW_DAG_TIMEZONE),
    schedule=LOCAL_DAG_SCHEDULE,
    catchup=False,
    max_active_runs=1,
    dagrun_timeout=timedelta(
        hours=int(os.environ.get("AIRFLOW_DAG_RUN_TIMEOUT_HOURS", "4"))
    ),
    tags=["ecom-etl", "local-prep", "bronze", "dbt"],
) as dag:
    bronze_ingest_once = BashOperator(
        task_id="bronze_ingest_once",
        bash_command=project_command(
            "SPARK_EXECUTION_MODE=direct TRIGGER=once STARTING_OFFSETS=latest "
            "scripts/run_bronze_streaming.sh"
        ),
    )

    validate_bronze = BashOperator(
        task_id="validate_bronze",
        bash_command=project_command(
            "SPARK_EXECUTION_MODE=direct scripts/validate_bronze.sh"
        ),
    )

    inspect_bronze = BashOperator(
        task_id="inspect_bronze",
        bash_command=project_command(
            "SPARK_EXECUTION_MODE=direct SAMPLE_SIZE=5 scripts/inspect_bronze.sh"
        ),
    )

    dbt_run_and_test_local = BashOperator(
        task_id="dbt_run_and_test_local",
        bash_command=project_command(
            "PYTHON_BIN=/opt/dbt-venv/bin/python scripts/run_local_dbt.sh"
        ),
    )

    bronze_ingest_once >> validate_bronze >> inspect_bronze >> dbt_run_and_test_local
