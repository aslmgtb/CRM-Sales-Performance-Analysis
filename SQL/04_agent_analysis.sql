-- =====================================================================
-- 04_agent_analysis.sql
-- Purpose : One summary row per agent, then rankings and tests built on it.
-- Input   : sales_teams, sales_pipeline_clean, products
-- Output  : agent_summary (35 rows)
-- Column notes:
--   spread_rate = (revenue - list price) / list price on WON deals, in %.
--                 Positive = sold above list price.
--   open_pipeline_value = list price of the agent's Prospecting + Engaging deals.
-- Start from sales_teams so the 5 agents with no deals still get a row
-- (their rates are NULL, not 0%).
-- =====================================================================

DROP TABLE IF EXISTS agent_summary;

CREATE TABLE agent_summary AS
WITH tb1 AS (
    SELECT
        st.sales_agent,
        COUNT(s.opportunity_id) AS total_deal_attempted,
        COUNT(*) FILTER (WHERE s.deal_stage IN ('Won','Lost')) AS closed_deals,
        COUNT(*) FILTER (WHERE s.deal_stage = 'Won')           AS won_count,
        COUNT(*) FILTER (WHERE s.deal_stage = 'Lost')          AS lost_count,
        COUNT(*) FILTER (WHERE s.deal_stage = 'Prospecting')   AS prospecting_count,
        COUNT(*) FILTER (WHERE s.deal_stage = 'Engaging')      AS engaging_count,
        COALESCE(SUM(p.sales_price) FILTER (WHERE s.deal_stage IN ('Prospecting','Engaging')), 0) AS open_pipeline_value,
        COALESCE(SUM(s.close_value) FILTER (WHERE s.deal_stage = 'Won'), 0) AS total_revenue,
        COALESCE(SUM(p.sales_price) FILTER (WHERE s.deal_stage = 'Won'), 0) AS list_price_won,
        ROUND(AVG(s.sales_cycle_days) FILTER (WHERE s.deal_stage = 'Won'), 2)  AS avg_won_cycle_days,
        ROUND(AVG(s.sales_cycle_days) FILTER (WHERE s.deal_stage = 'Lost'), 2) AS avg_lost_cycle_days
    FROM sales_teams st
    LEFT JOIN sales_pipeline_clean s ON s.sales_agent = st.sales_agent
    LEFT JOIN products p ON s.product = p.product
    GROUP BY st.sales_agent
)
SELECT
    sales_agent,
    total_deal_attempted,
    prospecting_count,
    engaging_count,
    closed_deals,
    won_count,
    lost_count,
    ROUND(won_count * 100.0 / NULLIF(closed_deals, 0), 2) AS win_rate,
    total_revenue,
    open_pipeline_value,
    ROUND(total_revenue / NULLIF(won_count, 0), 2) AS avg_won_revenue,
    total_revenue - list_price_won AS spread,
    ROUND((total_revenue - list_price_won) * 100.0 / NULLIF(list_price_won, 0), 2) AS spread_rate,
    avg_won_cycle_days,
    avg_lost_cycle_days
FROM tb1;

-- Check: the agent table must add up to the company totals
SELECT COUNT(*)                  AS agents,                -- 35
       SUM(total_deal_attempted) AS deals,                 -- 8,800
       SUM(won_count)            AS won,                   -- 4,238
       SUM(total_revenue)        AS revenue,               -- 10,005,534
       SUM(open_pipeline_value)  AS open_pipeline          -- 4,966,215
FROM agent_summary;

-- ---------------------------------------------------------------------
-- Rankings. Only agents with enough closed deals are ranked (at least the
-- 25th percentile among agents who have deals), so a tiny sample cannot top a list.
-- ---------------------------------------------------------------------

-- Top 5 by win rate (change DESC to ASC for the bottom 5)
SELECT sales_agent, closed_deals, win_rate, spread_rate, total_revenue,
       avg_won_cycle_days, avg_lost_cycle_days
FROM agent_summary
WHERE closed_deals >= (SELECT PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY closed_deals)
                       FROM agent_summary WHERE closed_deals > 0)
ORDER BY win_rate DESC, closed_deals DESC
LIMIT 5;
-- Company win rate is 63.15%. Among ranked agents the range is about 55% to 70%.

-- Top 5 by revenue
SELECT sales_agent, closed_deals, win_rate, total_revenue, spread_rate
FROM agent_summary
WHERE closed_deals > 0
ORDER BY total_revenue DESC
LIMIT 5;

-- Do price spread or lost-deal length explain win rate? (correlation, -1 to +1)
SELECT CORR(win_rate, spread_rate)         AS win_vs_spread,        -- about -0.25 (weak)
       CORR(win_rate, avg_lost_cycle_days) AS win_vs_lost_cycle     -- about -0.20 (weak)
FROM agent_summary
WHERE closed_deals > 0;

-- ---------------------------------------------------------------------
-- Scorecard: each ranked agent gets 1 to 5 on win rate, revenue and spread
-- (NTILE splits the agents into 5 equal groups, 5 = best).
-- weighted_score = win rate 40% + revenue 40% + spread 20%.
-- For the equal-weights ranking, change the ORDER BY to
--   equal_weight_total DESC, total_revenue DESC
-- ---------------------------------------------------------------------
WITH eligible AS (
    SELECT sales_agent, win_rate, total_revenue, spread_rate
    FROM agent_summary
    WHERE closed_deals >= (SELECT PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY closed_deals)
                           FROM agent_summary WHERE closed_deals > 0)
),
scores AS (
    SELECT sales_agent, win_rate, total_revenue, spread_rate,
           NTILE(5) OVER (ORDER BY win_rate)      AS win_score,
           NTILE(5) OVER (ORDER BY total_revenue) AS revenue_score,
           NTILE(5) OVER (ORDER BY spread_rate)   AS spread_score
    FROM eligible
)
SELECT sales_agent, win_rate, total_revenue, spread_rate,
       win_score, revenue_score, spread_score,
       win_score + revenue_score + spread_score AS equal_weight_total,
       ROUND((0.4 * win_score + 0.4 * revenue_score + 0.2 * spread_score)::numeric, 2) AS weighted_score
FROM scores
ORDER BY weighted_score DESC, total_revenue DESC
LIMIT 5;
-- Result: James Ascencio 3.80, then Darcel Schlecht, Vicki Laflamme and Corliss Cosme at 3.60.
-- James, Darcel and Vicki stay in the top 5 under both weightings.
