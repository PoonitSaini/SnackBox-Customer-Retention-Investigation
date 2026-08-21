-- ============================================================
-- Customer Retention Investigation
-- 04_root_cause_investigation.sql
-- Purpose: Test candidate explanations for why the
--          "influencer" acquisition channel retains at roughly
--          half the rate of every other channel by month 3.
--          Follows the discipline: rule out simple/structural
--          explanations with evidence before concluding.
-- ============================================================

-- ------------------------------------------------------------
-- HYPOTHESIS 1: Failed payments are driving the retention gap
-- NOTE: uses RAW billing_events, not billing_events_clean,
--       because billing_events_clean filters amount > 0, which
--       incidentally removes every failed-payment row (they
--       were generated with amount = 0).
-- ------------------------------------------------------------

-- Raw failed payment counts by channel 
SELECT c.acquisition_channel, COUNT(*) AS total_failed_payments
FROM customers c
JOIN billing_events b ON c.customer_id = b.customer_id
WHERE b.status = 'failed' AND b.customer_id IS NOT NULL
GROUP BY c.acquisition_channel
ORDER BY total_failed_payments DESC;

-- Failed payment RATE (failed / total billing attempts) by channel
-- This is the correct normalized comparison.
SELECT c.acquisition_channel,
    ROUND(100.0 * SUM(CASE WHEN b.status = 'failed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS failed_rate_pct
FROM customers c
JOIN billing_events b ON c.customer_id = b.customer_id
WHERE b.customer_id IS NOT NULL
GROUP BY c.acquisition_channel
ORDER BY failed_rate_pct DESC;

-- FINDING: Influencer failure rate (~2.96%) is only modestly
-- higher than the lowest channel, organic_search (~1.23%).
-- A ~1.7 point gap cannot explain a ~2x gap in retention.
-- CONCLUSION: Ruled out as the primary driver.


-- ------------------------------------------------------------
-- HYPOTHESIS 2: Influencer customers skew toward a different
--               plan tier mix than other channels
-- ------------------------------------------------------------
WITH customer_count AS (
    SELECT acquisition_channel, plan_tier, COUNT(*) AS total_customers_per_tier
    FROM customers_clean
    GROUP BY acquisition_channel, plan_tier
)
SELECT acquisition_channel, plan_tier, total_customers_per_tier,
    ROUND(100.0 * total_customers_per_tier / SUM(total_customers_per_tier) OVER (
        PARTITION BY acquisition_channel
    ), 2) AS pct_of_channel
FROM customer_count
ORDER BY acquisition_channel, pct_of_channel DESC;

-- FINDING: Influencer's plan mix (~53% classic / 23% deluxe /
-- 24% lite) closely resembles organic_search and paid_social.
-- No unusual skew toward a "cheap trial" tier.
-- CONCLUSION: Ruled out as the primary driver.


-- ------------------------------------------------------------
-- REMAINING / UNTESTABLE WITH CURRENT DATA:
--   - Discount/promo code usage at signup (not in this dataset)
--   - Onboarding/engagement quality (only billing data available)
--   - Customer intent/expectations at signup
-- See README.md for the full discussion and recommendations.
-- ------------------------------------------------------------