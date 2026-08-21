-- ============================================================
-- Customer Retention Investigation
-- 01_data_quality_checks.sql
-- Purpose: Detect data quality issues in raw customers and
--          billing_events tables before any analysis.
-- ============================================================

-- ------------------------------------------------------------
-- CHECK 1: Duplicate customer_id rows in customers
-- ------------------------------------------------------------
SELECT customer_id, COUNT(*) AS row_count
FROM customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- Follow-up: confirm whether the duplicate rows are fully
-- identical, or if they conflict on any column.
SELECT customer_id, signup_date, acquisition_channel, plan_tier, country,
    COUNT(*) AS row_count
FROM customers
GROUP BY customer_id, signup_date, acquisition_channel, plan_tier, country
HAVING COUNT(*) > 1;


-- ------------------------------------------------------------
-- CHECK 2: NULL customer_id in billing_events
-- ------------------------------------------------------------
SELECT COUNT(*) AS null_customer_id_rows
FROM billing_events
WHERE customer_id IS NULL;


-- ------------------------------------------------------------
-- CHECK 3: Negative amount on billing rows
-- (Likely refunds miscoded as standard charges)
-- ------------------------------------------------------------
SELECT *
FROM billing_events
WHERE amount < 0;

SELECT COUNT(*) AS negative_amount_rows
FROM billing_events
WHERE amount < 0;


-- ------------------------------------------------------------
-- CHECK 4: Inconsistent country labels in customers
-- ------------------------------------------------------------
SELECT DISTINCT country
FROM customers;

SELECT country, COUNT(*) AS row_count
FROM customers
GROUP BY country
ORDER BY row_count DESC;


-- ------------------------------------------------------------
-- CHECK 5: Duplicate billing events
-- ------------------------------------------------------------
SELECT customer_id, billing_date, status, amount, plan_tier, COUNT(*) AS row_count
FROM billing_events
GROUP BY customer_id, billing_date, status, amount, plan_tier
HAVING COUNT(*) > 1;


-- ------------------------------------------------------------
-- CHECK 6: NULL acquisition_channel in customers
-- ------------------------------------------------------------
SELECT DISTINCT acquisition_channel, COUNT(DISTINCT customer_id) as total_customers
FROM customers
GROUP BY  DISTINCT acquisition_channel
ORDER BY total_customers DESC