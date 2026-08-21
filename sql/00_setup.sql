-- ============================================================
-- Customer Retention Investigation
-- 00_setup.sql
-- Purpose: Create raw tables and load the CSV data
-- ============================================================

DROP TABLE IF EXISTS billing_events;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id            INT,
    signup_date            DATE,
    acquisition_channel    TEXT,
    plan_tier               TEXT,
    country                 TEXT
);

CREATE TABLE billing_events (
    billing_id      INT,
    customer_id     INT,
    billing_date    DATE,
    status          TEXT,
    amount          NUMERIC,
    plan_tier       TEXT
);


\copy customers FROM 'data/customers.csv' DELIMITER ',' CSV HEADER;
\copy billing_events FROM 'data/billing_events.csv' DELIMITER ',' CSV HEADER;

-- Sanity check row counts after load
SELECT 'customers' AS table_name, COUNT(*) FROM customers
UNION ALL
SELECT 'billing_events', COUNT(*) FROM billing_events;