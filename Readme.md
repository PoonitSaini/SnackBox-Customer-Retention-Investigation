# Project T5 — Customer Retention Investigation

## 1. Business Problem
Leadership at a subscription snack-box company suspects customer retention
"might be a problem" and has asked an analyst to investigate. No further
detail was given — the ask is deliberately ambiguous, mirroring a real
assignment.

## 2. Context
A synthetic snack-box subscription business. Customers sign up, are billed
monthly, and may cancel at any time. Customers are acquired through five
channels: paid social, organic search, referral, influencer, and email.

## 3. Business Questions
- What does "retention" mean here, and over what time window?
- Is retention getting worse over time, or is it stable?
- Is the problem broad-based, or concentrated in a specific segment
  (channel, plan tier, geography)?
- If a problem exists, what is driving it?

**Assumptions made (no stakeholder available to ask):**
- Retention = customer had a successful billing charge in a given month
  after joining (binary, monthly).
- Comparison baseline = cohort-over-cohort and channel-over-channel,
  since "problem" implies a decline or an outlier, not an absolute number.
- Both diagnosis (why) and measurement (how bad) are in scope.

## 4. Data
Two tables, synthetically generated:
- `customers` (658 raw rows): customer_id, signup_date,
  acquisition_channel, plan_tier, country
- `billing_events` (2,340 raw rows): billing_id, customer_id,
  billing_date, status, amount, plan_tier

**Time period:** signups Jan–Oct 2024, billing events through Jan 2025.

## 5. Data Quality Assessment
| Issue | Count | Risk if ignored |
|---|---|---|
| Duplicate `customer_id` rows in `customers` | 8 | Double-counts customers |
| NULL `customer_id` in `billing_events` | 6 | Breaks `NOT IN` queries; unattributable revenue |
| Negative `amount` on 'successful' rows | 4 | Distorts revenue if summed directly |
| Inconsistent `country` labels (US/usa/United States) | ~32 rows | Fragments country segment analysis |
| Duplicate billing events (same customer/date/amount/status) | 15 pairs | Inflates activity/revenue counts |
| NULL `acquisition_channel` | ~4% of rows | Silently disappears from channel breakdowns if not labeled |

See `sql/01_data_quality_checks.sql` for the detection queries.

## 6. Data Cleaning
- `customers_clean`: deduped via `ROW_NUMBER()` (partition by customer_id,
  not `SELECT DISTINCT`, to be robust to future non-identical duplicates);
  country standardized to `'US'`; NULL acquisition_channel labeled
  `'unknown'` rather than silently dropped.
- `billing_events_clean`: excludes NULL customer_id and negative-amount
  rows; duplicate events deduped on business-meaning columns
  (customer_id, billing_date, status, amount, plan_tier) rather than
  `billing_id`, since a real duplicate-event bug could generate a fresh id.

**Important caveat:** `billing_events_clean` filters `amount > 0`, which
incidentally removes all failed-payment rows (generated with amount = 0).
This is correct for revenue/retention counting, but the *raw*
`billing_events` table had to be used for the failed-payment-rate
investigation instead — "clean" is question-dependent, not a single
fixed definition.

See `sql/02_cleaning.sql`.

## 7. Analysis

### Overall cohort retention
Blended across all channels, retention declines from 100% to roughly
40–50% by month 3 — an expected decline, nothing alarming on its own.

### Retention segmented by acquisition channel (the real finding)
| Channel | Avg. Month-3 Retention |
|---|---|
| Influencer | **23.4%** |
| Paid social | 42.5% |
| Email | 45.4% |
| Referral | 46.1% |
| Organic search | 52.7% |
| Unknown | 68.3% (small, unverifiable segment) |

**Influencer-acquired customers churn at roughly twice the rate of every
other identifiable channel** — and influencer is the second-largest
channel by volume (109 customers), so this isn't a small, ignorable
segment quietly hiding inside the blended average.

See `sql/03_cohort_analysis.sql`.

## 8. Root Cause Investigation
Two candidate explanations were tested with evidence before drawing any
conclusion (per the discipline of decomposing before hypothesizing):

**Hypothesis 1 — Failed payments:** Influencer has the highest failed-payment
rate (2.96%) but the gap to the lowest channel (organic search, 1.23%) is
only ~1.7 percentage points — far too small to explain a ~2x retention gap.
**Ruled out** as the primary driver.

**Hypothesis 2 — Plan tier mix:** Influencer's plan mix (53% classic / 23%
deluxe / 24% lite) closely resembles organic search and paid social — no
unusual skew toward a cheaper or trial-like tier. **Ruled out** as the
primary driver.

**Conclusion:** The gap is not explained by billing issues or plan choice.
This points toward a behavioral/acquisition-quality explanation — e.g.,
influencer-driven signups being more impulsive or discount-driven (lower
intent) rather than a considered purchase decision. This dataset cannot
confirm this directly; it would require data not currently available
(discount code usage at signup, onboarding engagement, or cancellation
survey data).

See `sql/04_root_cause_investigation.sql`.

## 9. Recommendations
1. **Investigate discount/promo usage** at influencer signup (data not
   currently available) before concluding the channel itself is the problem.
2. **Do not cut influencer spend immediately** — the root cause is not
   confirmed, only two alternative explanations have been ruled out.
3. **Monitor** influencer cohort retention using the same channel-segmented
   cohort report on an ongoing monthly basis.
4. **Set a decision trigger**: if the pattern persists for 2–3 more
   cohorts, escalate to marketing/management to decide whether to reduce
   spend, adjust discount depth, or add channel-specific onboarding.

## 10. Limitations
- Synthetic data generated for training purposes, not a real company.
- Small sample size per channel (e.g., email n=64, influencer n=109) —
  percentage differences carry more noise than they would at scale.
- Only two root-cause hypotheses were testable with available data;
  discount usage, onboarding quality, and customer intent were not.
- Negative billing amounts were assumed to be miscoded refunds — an
  inference, not confirmed against a source system.
- "Active" is defined narrowly as "had a successful charge that month" —
  this does not capture product engagement separately from billing.

## 11. Interview Questions This Project Prepares Me For
- "Walk me through how you'd investigate a retention problem with no
  further detail from the stakeholder."
- "Why did you rule out failed payments as the cause?"
- "What's the difference between `COUNT(*)` and `COUNT(DISTINCT ...)`,
  and why did it matter here?"
- "Why did you use `ROW_NUMBER()` instead of `SELECT DISTINCT` to dedupe
  customers?"
- "What would make your conclusion about the influencer channel wrong?"
- "How would you explain this finding to a non-technical marketing manager?"