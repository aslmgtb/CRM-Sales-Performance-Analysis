-- =====================================================================
-- 03_headline_metrics.sql
-- Purpose : The five headline metrics, and the sales cycle patterns.
-- Input   : sales_pipeline_clean, products
-- Definitions:
--   win rate        = Won / (Won + Lost). Open deals are left out: their result is unknown.
--   avg deal size   = average close_value of Won deals only.
--   sales cycle     = close_date - engage_date (closed deals only).
-- =====================================================================

-- 1. Deals by stage
SELECT deal_stage, COUNT(*) AS deals
FROM sales_pipeline_clean
GROUP BY deal_stage
ORDER BY deals DESC;
-- expected: Won 4,238 | Lost 2,473 | Engaging 1,589 | Prospecting 500 (total 8,800)

-- 2. Win rate, revenue, average deal size
SELECT
    COUNT(*) FILTER (WHERE deal_stage = 'Won')  AS won,
    COUNT(*) FILTER (WHERE deal_stage = 'Lost') AS lost,
    ROUND(100.0 * COUNT(*) FILTER (WHERE deal_stage = 'Won')
          / COUNT(*) FILTER (WHERE deal_stage IN ('Won','Lost')), 2) AS win_rate_pct,
    SUM(close_value) FILTER (WHERE deal_stage = 'Won')               AS total_revenue,
    ROUND(AVG(close_value) FILTER (WHERE deal_stage = 'Won'), 2)     AS avg_deal_size
FROM sales_pipeline_clean;
-- expected: 4,238 | 2,473 | 63.15 | 10,005,534 | 2,360.91

-- 3. Sales cycle by stage: average AND median
--    The median shows what a typical deal does. The averages hide the two-hump shape.
SELECT deal_stage,
       ROUND(AVG(sales_cycle_days), 1) AS avg_days,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY sales_cycle_days) AS median_days,
       MIN(sales_cycle_days) AS min_days,
       MAX(sales_cycle_days) AS max_days
FROM sales_pipeline_clean
WHERE deal_stage IN ('Won','Lost')
GROUP BY deal_stage;
-- expected: Lost avg 41.5, median 14 | Won avg 51.8, median 57

-- 4. Open pipeline at list price, and expected revenue at the overall win rate
WITH wr AS (
    SELECT COUNT(*) FILTER (WHERE deal_stage = 'Won')::numeric
           / COUNT(*) FILTER (WHERE deal_stage IN ('Won','Lost')) AS rate
    FROM sales_pipeline_clean
)
SELECT s.deal_stage,
       SUM(p.sales_price) AS list_value,
       ROUND(SUM(p.sales_price) * wr.rate, 0) AS expected_revenue
FROM sales_pipeline_clean s
JOIN products p ON s.product = p.product
CROSS JOIN wr
WHERE s.deal_stage IN ('Prospecting','Engaging')
GROUP BY s.deal_stage, wr.rate;
-- expected list value: Engaging 3,892,229 | Prospecting 1,073,986 (total 4,966,215)
-- expected revenue: Engaging about 2.46 million (core estimate) | Prospecting about 0.68 million (upside)

-- 5. Share of won and lost deals that close within 14 days
SELECT deal_stage,
       ROUND(100.0 * COUNT(*) FILTER (WHERE sales_cycle_days <= 14) / COUNT(*), 1) AS pct_within_14_days
FROM sales_pipeline_clean
WHERE deal_stage IN ('Won','Lost')
GROUP BY deal_stage;
-- expected: Lost 50.5 | Won 36.7

-- 6. Cycle length buckets: deals and win rate inside each bucket
SELECT CASE WHEN sales_cycle_days <= 14 THEN '1. 0-14 days'
            WHEN sales_cycle_days <= 30 THEN '2. 15-30 days'
            WHEN sales_cycle_days <= 60 THEN '3. 31-60 days'
            ELSE '4. 61+ days' END AS cycle_bucket,
       COUNT(*) FILTER (WHERE deal_stage = 'Won')  AS won_deals,
       COUNT(*) FILTER (WHERE deal_stage = 'Lost') AS lost_deals,
       ROUND(100.0 * COUNT(*) FILTER (WHERE deal_stage = 'Won') / COUNT(*), 1) AS win_rate_pct
FROM sales_pipeline_clean
WHERE deal_stage IN ('Won','Lost')
GROUP BY cycle_bucket
ORDER BY cycle_bucket;
-- expected (won / lost / win rate):
--   0-14   1,557 / 1,249 / 55.5
--   15-30    260 /    97 / 72.8
--   31-60    377 /   192 / 66.3
--   61+    2,044 /   935 / 68.6
-- Deals closed within two weeks win less often than longer deals.
