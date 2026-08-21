-- ============================================================
-- Customer Retention Investigation
-- 02_cleaning.sql
-- Purpose: Produce clean base versions of customers and
--          billing_events, addressing every issue found in
--          01_data_quality_checks.sql. Downstream analysis
--          should always query these clean views, never the
--          raw tables directly.
-- ============================================================

-- ------------------------------------------------------------
-- CLEAN CUSTOMERS
--   - Removes duplicate customer_id rows (keeps 1 row per
--     customer; tiebreaker = earliest signup_date, since all
--     duplicates found were fully identical anyway)
--   - Standardizes country labels ('usa' / 'United States' -> 'US')
--   - NULL acquisition_channel labeled 'unknown'
  
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW customers_clean AS
WITH ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY signup_date
        ) AS rn,
        CASE
            WHEN country IN ('United States', 'usa') THEN 'US'
            ELSE country
        END AS country_clean,
        COALESCE(acquisition_channel, 'unknown') as clean_acquisition_channel
    FROM customers
)
SELECT
    customer_id,
    signup_date,
    clean_acquisition_channel as acquisition_channel,
    plan_tier,
    country_clean AS country
FROM ranked
WHERE rn = 1;


-- ------------------------------------------------------------
-- CLEAN BILLING EVENTS
--   - Excludes rows with NULL customer_id 
--   - Excludes rows with negative amount
--   - Removes duplicate billing events, deduped on the
--     business-meaning columns (customer_id, billing_date,
--     status, amount, plan_tier) — NOT on billing_id, since
--     a real duplicate-event bug could generate a new id
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW billing_events_clean AS
WITH ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id, billing_date, status, amount, plan_tier
            ORDER BY billing_id
        ) AS rn
    FROM billing_events
)
SELECT
    billing_id,
    customer_id,
    billing_date,
    status,
    amount,
    plan_tier
FROM ranked
WHERE rn = 1
    AND amount > 0
    AND customer_id IS NOT NULL;


-- ------------------------------------------------------------
-- Quick verification counts (compare to raw table counts)
-- ------------------------------------------------------------
SELECT 'customers_raw' AS source, COUNT(*) FROM customers
UNION ALL
SELECT 'customers_clean', COUNT(*) FROM customers_clean
UNION ALL
SELECT 'billing_events_raw', COUNT(*) FROM billing_events
UNION ALL
SELECT 'billing_events_clean', COUNT(*) FROM billing_events_clean;