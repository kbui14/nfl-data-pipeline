# Airflow image with our pipeline's tools added.
# The loaders and dbt get their OWN virtual environment, separate from Airflow's
# Python packages. Airflow and dbt pin many of the same libraries to different
# versions; keeping them apart avoids dependency conflicts.
FROM apache/airflow:3.4.0-python3.11

COPY requirements.txt /tmp/requirements.txt
RUN python -m venv /opt/airflow/pipeline-venv \
 && /opt/airflow/pipeline-venv/bin/pip install --no-cache-dir -r /tmp/requirements.txt
