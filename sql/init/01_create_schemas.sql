-- Runs automatically the first time the warehouse container starts.
-- "raw" holds data exactly as it arrives from nflverse.
-- dbt will create the cleaned-up schemas (staging, marts) later.
CREATE SCHEMA IF NOT EXISTS raw;
