-- ============================================================
-- Customer Retention Investigation
-- 03_cohort_analysis.sql
-- Purpose: Build cohort retention grids — overall, and
--          segmented by acquisition_channel — on top of the
--          clean views from 02_cleaning.sql.
-- ============================================================

-- ------------------------------------------------------------
-- 3A. OVERALL COHORT RETENTION (all channels blended)
-- ------------------------------------------------------------
WITH cohorts AS (
    SELECT customer_id,
        DATE_TRUNC('month', signup_date) AS cohort_month
    FROM customers_clean
),
activity AS (
    SELECT c.customer_id, c.cohort_month,
        (EXTRACT(YEAR FROM b.billing_date) - EXTRACT(YEAR FROM c.cohort_month)) * 12
            + (EXTRACT(MONTH FROM b.billing_date) - EXTRACT(MONTH FROM c.cohort_month)) AS months_since_joining
    FROM billing_events_clean b
    JOIN cohorts c ON b.customer_id = c.customer_id
),
cohort_grid AS (
    SELECT cohort_month, months_since_joining,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM activity
    GROUP BY cohort_month, months_since_joining
)
SELECT cohort_month, months_since_joining, active_customers,
    FIRST_VALUE(active_customers) OVER (
        PARTITION BY cohort_month ORDER BY months_since_joining
    ) AS cohort_size,
    ROUND(100.0 * active_customers / FIRST_VALUE(active_customers) OVER (
        PARTITION BY cohort_month ORDER BY months_since_joining
    ), 1) AS retention_pct
FROM cohort_grid
ORDER BY cohort_month, months_since_joining;


-- ------------------------------------------------------------
-- 3B. COHORT RETENTION SEGMENTED BY ACQUISITION CHANNEL
-- ------------------------------------------------------------
WITH cohorts AS (
    SELECT customer_id, acquisition_channel,
        DATE_TRUNC('month', signup_date) AS cohort_month
    FROM customers_clean
),
activity AS (
    SELECT c.customer_id, c.cohort_month, c.acquisition_channel,
        (EXTRACT(YEAR FROM b.billing_date) - EXTRACT(YEAR FROM c.cohort_month)) * 12
            + (EXTRACT(MONTH FROM b.billing_date) - EXTRACT(MONTH FROM c.cohort_month)) AS months_since_joining
    FROM billing_events_clean b
    JOIN cohorts c ON b.customer_id = c.customer_id
),
cohort_grid AS (
    SELECT acquisition_channel, cohort_month, months_since_joining,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM activity
    GROUP BY acquisition_channel, cohort_month, months_since_joining
),
retention_grid AS (
    SELECT acquisition_channel, cohort_month, months_since_joining, active_customers,
        FIRST_VALUE(active_customers) OVER (
            PARTITION BY acquisition_channel, cohort_month ORDER BY months_since_joining
        ) AS cohort_size,
        ROUND(100.0 * active_customers / FIRST_VALUE(active_customers) OVER (
            PARTITION BY acquisition_channel, cohort_month ORDER BY months_since_joining
        ), 1) AS retention_pct
    FROM cohort_grid
)
SELECT * FROM retention_grid
ORDER BY acquisition_channel, cohort_month, months_since_joining;


-- ------------------------------------------------------------
-- 3C. SUMMARY: AVERAGE OF MONTH-3 RETENTION BY CHANNEL
-- ------------------------------------------------------------
WITH cohorts AS (
    SELECT customer_id, acquisition_channel,
        DATE_TRUNC('month', signup_date) AS cohort_month
    FROM customers_clean
),
activity AS (
    SELECT c.customer_id, c.cohort_month, c.acquisition_channel,
        (EXTRACT(YEAR FROM b.billing_date) - EXTRACT(YEAR FROM c.cohort_month)) * 12
            + (EXTRACT(MONTH FROM b.billing_date) - EXTRACT(MONTH FROM c.cohort_month)) AS months_since_joining
    FROM billing_events_clean b
    JOIN cohorts c ON b.customer_id = c.customer_id
),
cohort_grid AS (
    SELECT acquisition_channel, cohort_month, months_since_joining,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM activity
    GROUP BY acquisition_channel, cohort_month, months_since_joining
),
retention_grid AS (
    SELECT acquisition_channel, cohort_month, months_since_joining, active_customers,
        FIRST_VALUE(active_customers) OVER (
            PARTITION BY acquisition_channel, cohort_month ORDER BY months_since_joining
        ) AS cohort_size,
        ROUND(100.0 * active_customers / FIRST_VALUE(active_customers) OVER (
            PARTITION BY acquisition_channel, cohort_month ORDER BY months_since_joining
        ), 1) AS retention_pct
    FROM cohort_grid
)
SELECT acquisition_channel,
    ROUND(AVG(retention_pct), 1) AS avg_month_3_retention
FROM retention_grid
WHERE months_since_joining = 3
GROUP BY acquisition_channel
ORDER BY avg_month_3_retention;