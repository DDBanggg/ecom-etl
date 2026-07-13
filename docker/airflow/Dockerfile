FROM apache/airflow:2.10.5-python3.12

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        apt-transport-https \
        ca-certificates \
        curl \
        git \
        gnupg \
        openjdk-17-jre-headless \
        procps \
    && curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg \
        | gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
        > /etc/apt/sources.list.d/google-cloud-sdk.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends google-cloud-cli \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

USER airflow

COPY requirements-dev.txt /tmp/ecom-etl-requirements-dev.txt
RUN pip install --no-cache-dir pyspark==3.5.1

USER root

RUN python -m venv /opt/dbt-venv \
    && chown -R airflow:0 /opt/dbt-venv

USER airflow

RUN /opt/dbt-venv/bin/pip install --no-cache-dir \
        -r /tmp/ecom-etl-requirements-dev.txt

USER root

ARG SPARK_KAFKA_VERSION=3.5.0
ARG KAFKA_CLIENTS_VERSION=3.4.1
ARG COMMONS_POOL_VERSION=2.11.1

RUN mkdir -p /opt/spark-jars \
    && curl -fsSL "https://repo1.maven.org/maven2/org/apache/spark/spark-sql-kafka-0-10_2.12/${SPARK_KAFKA_VERSION}/spark-sql-kafka-0-10_2.12-${SPARK_KAFKA_VERSION}.jar" \
        -o "/opt/spark-jars/org.apache.spark_spark-sql-kafka-0-10_2.12-${SPARK_KAFKA_VERSION}.jar" \
    && curl -fsSL "https://repo1.maven.org/maven2/org/apache/spark/spark-token-provider-kafka-0-10_2.12/${SPARK_KAFKA_VERSION}/spark-token-provider-kafka-0-10_2.12-${SPARK_KAFKA_VERSION}.jar" \
        -o "/opt/spark-jars/org.apache.spark_spark-token-provider-kafka-0-10_2.12-${SPARK_KAFKA_VERSION}.jar" \
    && curl -fsSL "https://repo1.maven.org/maven2/org/apache/kafka/kafka-clients/${KAFKA_CLIENTS_VERSION}/kafka-clients-${KAFKA_CLIENTS_VERSION}.jar" \
        -o "/opt/spark-jars/org.apache.kafka_kafka-clients-${KAFKA_CLIENTS_VERSION}.jar" \
    && curl -fsSL "https://repo1.maven.org/maven2/org/apache/commons/commons-pool2/${COMMONS_POOL_VERSION}/commons-pool2-${COMMONS_POOL_VERSION}.jar" \
        -o "/opt/spark-jars/org.apache.commons_commons-pool2-${COMMONS_POOL_VERSION}.jar" \
    && chown -R airflow:0 /opt/spark-jars

USER airflow
